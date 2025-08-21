from asyncio import sleep
from fastapi import FastAPI, HTTPException, Depends, BackgroundTasks
from sqlalchemy import create_engine, Column, Integer, String, DateTime, text
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import sessionmaker, Session
from pydantic import BaseModel
from datetime import datetime
from typing import List, Optional
import time
import os

# Database configuration
DATABASE_URL = "mysql+pymysql://user:password@localhost:3306/testdb"

# Create SQLAlchemy engine
engine = create_engine(DATABASE_URL, echo=True)
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()

# Database Models
class Server(Base):
    __tablename__ = "servers"
    
    id = Column(Integer, primary_key=True, index=True)
    status = Column(String(100), nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)

# Create tables
Base.metadata.create_all(bind=engine)

# FastAPI app
app = FastAPI()

# Dependency to get database session
def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

async def server_creation_backgroung(server_id: int):
    # Create a new database session for the background task
    db = SessionLocal()
    try:
        # Get the server by ID
        db_server = db.query(Server).filter(Server.id == server_id).first()
        if not db_server:
            return
        
        await sleep(10)
        
        db_server.status = "Testing"
        db.commit()
        db.refresh(db_server)

        await sleep(10)
        db_server.status = "Ready"
        db.commit()
        db.refresh(db_server)
    finally:
        db.close()


@app.post("/server")
def create_server(background_tasks: BackgroundTasks, db: Session = Depends(get_db)):
    # Create the server first
    db_server = Server(status="Initializing")
    db.add(db_server)
    db.commit()
    db.refresh(db_server)
    
    # Start the background task with the server ID
    background_tasks.add_task(server_creation_backgroung, db_server.id)
    return {"message": "Server created", "server_id": db_server.id}

@app.get("/short/status/{server_id}")
def get_server(server_id: int, db: Session = Depends(get_db)):
    db_server = db.query(Server).filter(Server.id == server_id).first()
    if db_server is None:
        raise HTTPException(status_code=404, detail="Server not found")
    return {
        "status": db_server.status,
    }

@app.get("/long/status/{server_id}")
def get_server_long_poll(server_id: int):
    # Create initial session to check if server exists
    db = SessionLocal()
    try:
        db_server = db.query(Server).filter(Server.id == server_id).first()
        if db_server is None:
            raise HTTPException(status_code=404, detail="Server not found")
        previous_status = db_server.status
    finally:
        db.close()
    
    while True:
        time.sleep(2)
        
        # Create a completely new session for each check to avoid caching
        fresh_db = SessionLocal()
        try:
            current_server_state = fresh_db.query(Server).filter(Server.id == server_id).first()
            current_status = current_server_state.status
            
            if current_status != previous_status:
                return {
                    "status": current_status,
                }
        finally:
            fresh_db.close()


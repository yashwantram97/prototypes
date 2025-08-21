from fastapi import Depends, FastAPI, HTTPException
from sqlalchemy import Boolean, create_engine
from sqlalchemy.orm import sessionmaker, Session
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy import Column, Integer, String, DateTime
from datetime import datetime

DATABASE_URL_1 = "mysql+pymysql://user:password@localhost:3307/testdb1"
DATABASE_URL_2 = "mysql+pymysql://user:password@localhost:3308/testdb2"
DATABASE_URL_3 = "mysql+pymysql://user:password@localhost:3309/testdb3"

app = FastAPI()

engine_1 = create_engine(DATABASE_URL_1, echo=True)
SessionLocal_1 = sessionmaker(autocommit=False, autoflush=False, bind=engine_1)

engine_2 = create_engine(DATABASE_URL_2, echo=True)
SessionLocal_2 = sessionmaker(autocommit=False, autoflush=False, bind=engine_2)

engine_3 = create_engine(DATABASE_URL_3, echo=True)
SessionLocal_3 = sessionmaker(autocommit=False, autoflush=False, bind=engine_3)

Base_1 = declarative_base()
Base_2 = declarative_base()
Base_3 = declarative_base()

# Database Models
class UserStatus(Base_1):
    __tablename__ = "user_status"
    
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, nullable=False)
    logged_in = Column(Boolean, nullable=False)

class UserStatus(Base_2):
    __tablename__ = "user_status"
    
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, nullable=False)
    logged_in = Column(Boolean, nullable=False)

class UserStatus(Base_3):
    __tablename__ = "user_status"
    
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, nullable=False)
    logged_in = Column(Boolean, nullable=False)

# Create tables
Base_1.metadata.create_all(bind=engine_1)
Base_2.metadata.create_all(bind=engine_2)
Base_3.metadata.create_all(bind=engine_3)

def get_db_session(user_id: int):
    if user_id % 3 == 0:
        return SessionLocal_1()
    elif user_id % 3 == 1:
        return SessionLocal_2()
    else:
        return SessionLocal_3()
    
@app.post("/user")
def create_user(user_id: int, db: Session = Depends(get_db_session)):
    db_user = UserStatus(id=user_id, user_id=user_id, logged_in=True)
    db.add(db_user)
    db.commit()
    db.refresh(db_user)
    return db_user

@app.get("/status/{user_id}")
def get_user_status(user_id: int, db: Session = Depends(get_db_session)):
    db_user = db.query(UserStatus).filter(UserStatus.user_id == user_id).first()
    if db_user is None:
        raise HTTPException(status_code=404, detail="User not found")
    return {
        "user_id": db_user.user_id,
        "logged_in": db_user.logged_in,
    }







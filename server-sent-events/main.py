import asyncio
from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from sse_starlette.sse import EventSourceResponse

app = FastAPI()

# Add CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  
    allow_credentials=True,
    allow_methods=["GET", "POST"],
    allow_headers=["*"],
)

@app.get("/events")
async def sse(request: Request):
    async def event_generator():
        try:
            for i in range(10):
                if await request.is_disconnected():
                    print("Client disconnected")
                    break
                print(f"Sending event {i}")
                yield {
                    "data": f"Event {i}"                             
                }
                await asyncio.sleep(1)
        except asyncio.CancelledError:
            print("Event generator cancelled")
            raise
        finally:
            print("Event generator cleanup completed")

    return EventSourceResponse(event_generator())

@app.get("/")
async def get():
    return FileResponse("index.html")
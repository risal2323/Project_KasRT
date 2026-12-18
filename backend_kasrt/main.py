import os
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles

from routers import (
    auth,
    users,
    kategori,
    metode,
    kas_masuk,
    kas_keluar,
    dashboard
)

app = FastAPI(
    title="Sistem Manajemen Kas RT API",
    description="REST API backend untuk pengelolaan kas RT, iuran warga, verifikasi transfer, dan pembukuan.",
    version="1.0.0"
)

# 1. CORS Middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 2. Folder Upload & Mount Folder Statis /uploads
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
UPLOAD_DIR = os.path.join(BASE_DIR, "uploads")

os.makedirs(os.path.join(UPLOAD_DIR, "bukti_transfer"), exist_ok=True)
os.makedirs(os.path.join(UPLOAD_DIR, "nota"), exist_ok=True)
os.makedirs(os.path.join(UPLOAD_DIR, "qris"), exist_ok=True)

app.mount("/uploads", StaticFiles(directory=UPLOAD_DIR), name="uploads")

# 3. Mendaftarkan Seluruh Router Endpoint
app.include_router(auth.router)
app.include_router(users.router)
app.include_router(kategori.router)
app.include_router(metode.router)
app.include_router(kas_masuk.router)
app.include_router(kas_keluar.router)
app.include_router(dashboard.router)


@app.get("/", tags=["Root"])
def root():
    return {
        "status": "success",
        "message": "Backend REST API Kas RT berjalan normal.",
        "docs_url": "/docs",
        "redoc_url": "/redoc"
    }


if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)


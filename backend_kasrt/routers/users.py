from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.orm import Session
from typing import List, Optional
from database import get_db
import models
import schemas

router = APIRouter(prefix="/api/users", tags=["Users"])


@router.get("", response_model=List[schemas.UserResponse])
def get_all_users(
    role: Optional[str] = Query(None, description="Filter berdasarkan role (bendahara / warga)"),
    db: Session = Depends(get_db)
):
    query = db.query(models.User)
    if role:
        query = query.filter(models.User.role == role)
    return query.all()


@router.get("/{user_id}", response_model=schemas.UserResponse)
def get_user_by_id(user_id: int, db: Session = Depends(get_db)):
    user = db.query(models.User).filter(models.User.id_user == user_id).first()
    if not user:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User tidak ditemukan")
    return user


@router.post("", response_model=schemas.UserResponse, status_code=status.HTTP_201_CREATED)
def create_user(payload: schemas.UserCreate, db: Session = Depends(get_db)):
    existing = db.query(models.User).filter(models.User.email == payload.email).first()
    if existing:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Email sudah terdaftar"
        )
    
    new_user = models.User(
        nama_kk=payload.nama_kk,
        no_rumah=payload.no_rumah,
        no_hp=payload.no_hp,
        email=payload.email,
        password=payload.password,
        role=payload.role,
        status_huni=payload.status_huni or "Tetap"
    )
    db.add(new_user)
    db.commit()
    db.refresh(new_user)
    return new_user


@router.put("/{user_id}", response_model=schemas.UserResponse)
def update_user(user_id: int, payload: schemas.UserUpdate, db: Session = Depends(get_db)):
    user = db.query(models.User).filter(models.User.id_user == user_id).first()
    if not user:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User tidak ditemukan")

    if payload.email and payload.email != user.email:
        conflict = db.query(models.User).filter(models.User.email == payload.email).first()
        if conflict:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Email sudah digunakan oleh user lain"
            )
        user.email = payload.email

    if payload.nama_kk is not None:
        user.nama_kk = payload.nama_kk
    if payload.no_rumah is not None:
        user.no_rumah = payload.no_rumah
    if payload.no_hp is not None:
        user.no_hp = payload.no_hp
    if payload.password is not None and payload.password.strip():
        user.password = payload.password
    if payload.role is not None:
        user.role = payload.role
    if payload.status_huni is not None:
        user.status_huni = payload.status_huni

    db.commit()
    db.refresh(user)
    return user


@router.delete("/{user_id}", status_code=status.HTTP_200_OK)
def delete_user(user_id: int, db: Session = Depends(get_db)):
    user = db.query(models.User).filter(models.User.id_user == user_id).first()
    if not user:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User tidak ditemukan")

    db.delete(user)
    db.commit()
    return {"message": f"User dengan ID {user_id} berhasil dihapus"}


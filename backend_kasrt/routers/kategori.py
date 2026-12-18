from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List
from database import get_db
import models
import schemas

router = APIRouter(prefix="/api/kategori", tags=["Kategori Iuran"])


@router.get("", response_model=List[schemas.KategoriResponse])
def get_all_kategori(db: Session = Depends(get_db)):
    return db.query(models.KategoriIuran).all()


@router.get("/{kategori_id}", response_model=schemas.KategoriResponse)
def get_kategori_by_id(kategori_id: int, db: Session = Depends(get_db)):
    kategori = db.query(models.KategoriIuran).filter(models.KategoriIuran.id_kategori == kategori_id).first()
    if not kategori:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Kategori iuran tidak ditemukan")
    return kategori


@router.post("", response_model=schemas.KategoriResponse, status_code=status.HTTP_201_CREATED)
def create_kategori(payload: schemas.KategoriCreate, db: Session = Depends(get_db)):
    new_kategori = models.KategoriIuran(
        nama_iuran=payload.nama_iuran,
        jenis=payload.jenis,
        nominal=payload.nominal,
        is_active=payload.is_active if payload.is_active is not None else True
    )
    db.add(new_kategori)
    db.commit()
    db.refresh(new_kategori)
    return new_kategori


@router.put("/{kategori_id}", response_model=schemas.KategoriResponse)
def update_kategori(kategori_id: int, payload: schemas.KategoriUpdate, db: Session = Depends(get_db)):
    kategori = db.query(models.KategoriIuran).filter(models.KategoriIuran.id_kategori == kategori_id).first()
    if not kategori:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Kategori iuran tidak ditemukan")

    if payload.nama_iuran is not None:
        kategori.nama_iuran = payload.nama_iuran
    if payload.jenis is not None:
        kategori.jenis = payload.jenis
    if payload.nominal is not None:
        kategori.nominal = payload.nominal
    if payload.is_active is not None:
        kategori.is_active = payload.is_active

    db.commit()
    db.refresh(kategori)
    return kategori


@router.delete("/{kategori_id}", status_code=status.HTTP_200_OK)
def delete_kategori(kategori_id: int, db: Session = Depends(get_db)):
    kategori = db.query(models.KategoriIuran).filter(models.KategoriIuran.id_kategori == kategori_id).first()
    if not kategori:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Kategori iuran tidak ditemukan")

    db.delete(kategori)
    db.commit()
    return {"message": f"Kategori iuran dengan ID {kategori_id} berhasil dihapus"}


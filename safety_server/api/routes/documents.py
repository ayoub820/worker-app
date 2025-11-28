# safety_server/api/routes/documents.py
"""
Documents API – ergonomic guidelines & safety procedures
Fully async, role-based, pagination, category filter, CRUD
"""
from typing import List, Optional

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, and_, or_
from pydantic import BaseModel

from database import get_db
from core.security import get_current_user
from schemas import DocumentOut, DocumentCreate
from models import User, Document

router = APIRouter()

# ------------------------------------------------------------------
# LIST – filter by category, paginated, newest first
# ------------------------------------------------------------------
@router.get("/", response_model=List[DocumentOut])
async def list_documents(
    category: Optional[str] = None,
    skip: int = 0,
    limit: int = 100,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    if limit > 200:
        raise HTTPException(400, "max limit 200")

    stmt = select(Document).offset(skip).limit(limit).order_by(Document.created_at.desc())
    if category:
        stmt = stmt.filter(Document.category == category)

    rows = await db.scalars(stmt)
    return [DocumentOut.model_validate(d) for d in rows]

# ------------------------------------------------------------------
# CATEGORIES – distinct list
# ------------------------------------------------------------------
class CategoriesOut(BaseModel):
    categories: List[str]

@router.get("/categories", response_model=CategoriesOut)
async def get_categories(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    cats = await db.scalars(select(Document.category).distinct())
    return CategoriesOut(categories=[c for c in cats if c is not None])

# ------------------------------------------------------------------
# SINGLE DOCUMENT
# ------------------------------------------------------------------
@router.get("/{document_id}", response_model=DocumentOut)
async def get_document(
    document_id: int,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    doc = await db.scalar(select(Document).filter(Document.id == document_id))
    if not doc:
        raise HTTPException(404, "Document not found")
    return DocumentOut.model_validate(doc)

# ------------------------------------------------------------------
# CREATE – admin / supervisor only
# ------------------------------------------------------------------
@router.post("/", response_model=DocumentOut)
async def create_document(
    body: DocumentCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    if current_user.role not in ("admin", "supervisor"):
        raise HTTPException(403, "Insufficient permissions")

    doc = Document(
        title=body.title,
        description=body.description,
        category=body.category,
        content=body.content,
        file_url=body.file_url,
        thumbnail_url=body.thumbnail_url,
    )
    db.add(doc)
    await db.commit()
    await db.refresh(doc)
    return DocumentOut.model_validate(doc)

# ------------------------------------------------------------------
# DELETE – admin / supervisor only
# ------------------------------------------------------------------
@router.delete("/{document_id}")
async def delete_document(
    document_id: int,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    if current_user.role not in ("admin", "supervisor"):
        raise HTTPException(403, "Insufficient permissions")

    doc = await db.scalar(select(Document).filter(Document.id == document_id))
    if not doc:
        raise HTTPException(404, "Document not found")

    await db.delete(doc)
    await db.commit()
    return {"success": True, "message": "Document deleted"}
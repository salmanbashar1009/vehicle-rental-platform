"""Pydantic schemas and service/router helpers for public website contact inquiries."""

from datetime import datetime
from uuid import UUID

from fastapi import APIRouter, Depends, Request, status
from pydantic import BaseModel, ConfigDict, EmailStr, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import NotFoundError
from app.database.session import get_db_session
from app.modules.audit.service import AuditService
from app.modules.authentication.dependencies import CurrentActor, require_permissions
from app.modules.crm.models import ContactInquiry


class ContactInquiryCreateRequest(BaseModel):
    """Public contact / support inquiry submission payload."""

    model_config = ConfigDict(extra="forbid")

    full_name: str = Field(..., min_length=2, max_length=160)
    email: EmailStr
    phone: str | None = Field(default=None, min_length=6, max_length=32)
    subject: str = Field(default="General Inquiry", min_length=2, max_length=160)
    message: str = Field(..., min_length=10, max_length=3000)


class InquiryStatusUpdateRequest(BaseModel):
    """Update inquiry triage status."""

    model_config = ConfigDict(extra="forbid")

    status: str = Field(..., pattern=r"^(new|in_progress|resolved)$")


class ContactInquiryResponse(BaseModel):
    """Serialized public contact inquiry."""

    model_config = ConfigDict(from_attributes=True)

    id: UUID
    full_name: str
    email: str
    phone: str | None
    subject: str
    message: str
    status: str
    created_at: datetime


public_inquiry_router = APIRouter(prefix="/public/inquiries", tags=["Public Catalogue"])
crm_inquiry_router = APIRouter(prefix="/crm/inquiries", tags=["Corporate & CRM"])


@public_inquiry_router.post(
    "", response_model=ContactInquiryResponse, status_code=status.HTTP_201_CREATED
)
async def submit_public_inquiry(
    payload: ContactInquiryCreateRequest,
    request: Request,
    session: AsyncSession = Depends(get_db_session),
) -> ContactInquiryResponse:
    """Persist a public contact inquiry for dispatch/support follow-up."""
    row = ContactInquiry(
        full_name=payload.full_name.strip(),
        email=payload.email.lower(),
        phone=payload.phone.strip() if payload.phone else None,
        subject=payload.subject.strip(),
        message=payload.message.strip(),
    )
    session.add(row)
    await session.flush()
    AuditService.record(
        session,
        actor_id=None,
        actor_role="public",
        action="inquiry.created",
        resource_type="contact_inquiry",
        resource_id=str(row.id),
        after_state={"email": row.email, "subject": row.subject},
        correlation_id=getattr(request.state, "correlation_id", None),
    )
    await session.commit()
    await session.refresh(row)
    return ContactInquiryResponse.model_validate(row)


@crm_inquiry_router.get("", response_model=list[ContactInquiryResponse])
async def list_crm_inquiries(
    _actor: CurrentActor = Depends(require_permissions("bookings.read")),
    session: AsyncSession = Depends(get_db_session),
) -> list[ContactInquiryResponse]:
    """List submitted customer inquiries newest-first."""
    rows = (
        (await session.execute(select(ContactInquiry).order_by(ContactInquiry.created_at.desc())))
        .scalars()
        .all()
    )
    return [ContactInquiryResponse.model_validate(r) for r in rows]


@crm_inquiry_router.patch("/{inquiry_id}", response_model=ContactInquiryResponse)
async def update_crm_inquiry_status(
    inquiry_id: UUID,
    payload: InquiryStatusUpdateRequest,
    _actor: CurrentActor = Depends(require_permissions("bookings.write")),
    session: AsyncSession = Depends(get_db_session),
) -> ContactInquiryResponse:
    """Update triage status on a customer inquiry."""
    row = (
        await session.execute(select(ContactInquiry).where(ContactInquiry.id == inquiry_id))
    ).scalar_one_or_none()
    if row is None:
        raise NotFoundError("Inquiry not found.")
    row.status = payload.status
    await session.commit()
    await session.refresh(row)
    return ContactInquiryResponse.model_validate(row)

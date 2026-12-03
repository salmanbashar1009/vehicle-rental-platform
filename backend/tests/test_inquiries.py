"""Integration tests for public contact inquiry submission and staff CRM triage."""

from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession

from tests.phase5_fixtures import bootstrap_phase5_scenario


async def test_public_inquiry_and_crm_triage_rbac(
    client: AsyncClient, db_session: AsyncSession
) -> None:
    """Public inquiries persist cleanly and only staff with bookings permissions can triage."""
    ctx = await bootstrap_phase5_scenario(client, db_session)
    own_hdr = {"Authorization": f"Bearer {ctx['owner_token']}"}
    cust_hdr = {"Authorization": f"Bearer {ctx['cust_token']}"}

    created = await client.post(
        "/api/v1/public/inquiries",
        json={
            "full_name": "Claire Bennett",
            "email": "claire@enterprise.example",
            "phone": "+15550109988",
            "subject": "Corporate Shuttle Contract",
            "message": "Need 3 executive vans daily for headquarters shuttle service.",
        },
    )
    assert created.status_code == 201
    inq = created.json()
    assert inq["status"] == "new"

    # Unauthenticated and customer roles cannot view staff CRM inquiries
    assert (await client.get("/api/v1/crm/inquiries")).status_code == 401
    assert (await client.get("/api/v1/crm/inquiries", headers=cust_hdr)).status_code == 403

    listed = await client.get("/api/v1/crm/inquiries", headers=own_hdr)
    assert listed.status_code == 200
    assert any(item["id"] == inq["id"] for item in listed.json())

    patched = await client.patch(
        f"/api/v1/crm/inquiries/{inq['id']}",
        headers=own_hdr,
        json={"status": "resolved"},
    )
    assert patched.status_code == 200
    assert patched.json()["status"] == "resolved"

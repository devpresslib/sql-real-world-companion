# Chapter 7 window functions pilot

Use the pinned PostgreSQL image from the companion lab. The nine records in fixture.sql form a session-local synthetic teaching slice.

To use the standalone verification container:

    docker run --rm -d --name apf-pilot-pg17 -e POSTGRES_HOST_AUTH_METHOD=trust postgres:17.12-bookworm
    docker exec apf-pilot-pg17 pg_isready -U postgres
    python companion/pilot/verify.py --check

No port is published. Use the trust setting only in this isolated local container. Once verification is complete, stop it with docker stop apf-pilot-pg17.

Run the verification script without --check to refresh the CSV tables and hashes after an intentional SQL change. In a local interactive psql session, load fixture.sql with the psql include command and run any query under queries/ in the same session.

The query list contains the fixture presentation, nine worked calculations and four exercise checks. SQL and result tables in the manuscript are included directly from companion sources at build time. The original CSV spells database NULL as NULL. The fixture contains no literal text fields that could use that spelling as an ordinary value.

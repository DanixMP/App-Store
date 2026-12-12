"""Give media links a public session reference distinct from the session digest."""

import sqlalchemy as sa
from alembic import op

revision = "0002"
down_revision = "0001"
branch_labels = None
depends_on = None


def upgrade():
    op.add_column("sessions", sa.Column("link_id", sa.String(32)))
    op.execute("UPDATE sessions SET link_id = lower(hex(randomblob(16)))")
    with op.batch_alter_table("sessions") as table:
        table.alter_column("link_id", existing_type=sa.String(32), nullable=False)
        table.create_unique_constraint("uq_sessions_link_id", ["link_id"])


def downgrade():
    with op.batch_alter_table("sessions") as table:
        table.drop_constraint("uq_sessions_link_id", type_="unique")
        table.drop_column("link_id")

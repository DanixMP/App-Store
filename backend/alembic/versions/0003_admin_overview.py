"""Add classless super admins and account creation provenance."""

import sqlalchemy as sa
from alembic import op

revision = "0003"
down_revision = "0002"
branch_labels = None
depends_on = None


def upgrade():
    with op.batch_alter_table("users") as table:
        table.alter_column("classroom_id", existing_type=sa.Integer(), nullable=True)
        table.add_column(sa.Column("super_admin", sa.Boolean(), nullable=False, server_default=sa.false()))
        table.add_column(sa.Column("created_at", sa.BigInteger()))
        table.add_column(sa.Column("created_via", sa.String(8)))
        table.add_column(sa.Column("created_by", sa.String(255)))
        table.create_check_constraint(
            "ck_users_admin_class",
            "super_admin = (classroom_id IS NULL) AND NOT (super_admin AND professor)",
        )


def downgrade():
    if op.get_bind().exec_driver_sql("SELECT 1 FROM users WHERE super_admin = 1 LIMIT 1").first():
        raise RuntimeError("Remove super admin accounts before downgrading.")
    with op.batch_alter_table("users") as table:
        table.drop_constraint("ck_users_admin_class", type_="check")
        table.drop_column("created_by")
        table.drop_column("created_via")
        table.drop_column("created_at")
        table.drop_column("super_admin")
        table.alter_column("classroom_id", existing_type=sa.Integer(), nullable=False)

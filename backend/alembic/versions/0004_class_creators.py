"""Give professors access to the classrooms they create."""

from alembic import op

revision = "0004"
down_revision = "0003"
branch_labels = None
depends_on = None


def upgrade():
    # SQLite can add a nullable foreign key without rebuilding the classes table.
    op.execute("ALTER TABLE classes ADD COLUMN created_by_id INTEGER REFERENCES users(id)")
    op.create_index("ix_classes_created_by_id", "classes", ["created_by_id"])


def downgrade():
    op.drop_index("ix_classes_created_by_id", table_name="classes")
    op.drop_column("classes", "created_by_id")

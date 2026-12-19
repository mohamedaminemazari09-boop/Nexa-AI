"""Add private notes to family members."""
from alembic import op
import sqlalchemy as sa

revision = "0003_family_notes"
down_revision = "0002_family_members"
branch_labels = None
depends_on = None

def upgrade():
    op.add_column("family_members", sa.Column("notes", sa.Text(), nullable=True))

def downgrade():
    op.drop_column("family_members", "notes")

"""Add account-private family tree members."""
from alembic import op
import sqlalchemy as sa

revision = "0002_family_members"
down_revision = "0001_initial"
branch_labels = None
depends_on = None

def upgrade():
    op.create_table(
        "family_members",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("owner_user_id", sa.Integer(), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("name", sa.String(length=100), nullable=False),
        sa.Column("relationship_to_owner", sa.String(length=80), nullable=False),
        sa.Column("age_years", sa.Integer(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_family_members_owner_user_id", "family_members", ["owner_user_id"])

def downgrade():
    op.drop_index("ix_family_members_owner_user_id", table_name="family_members")
    op.drop_table("family_members")

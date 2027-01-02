"""add shoppinglist show_in_all

Revision ID: f4b7d2e8a1c6
Revises: d8b3f6a1c4e9
Create Date: 2026-12-28 12:00:00.000000

"""
from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = 'f4b7d2e8a1c6'
down_revision = 'd8b3f6a1c4e9'
branch_labels = None
depends_on = None


def upgrade():
    # False on purpose: every existing list stays a normal list
    with op.batch_alter_table('shoppinglist', schema=None) as batch_op:
        batch_op.add_column(sa.Column('show_in_all', sa.Boolean(), nullable=False, server_default=sa.false()))


def downgrade():
    with op.batch_alter_table('shoppinglist', schema=None) as batch_op:
        batch_op.drop_column('show_in_all')

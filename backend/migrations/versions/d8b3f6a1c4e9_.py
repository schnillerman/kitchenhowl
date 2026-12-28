"""add hidden categories per shopping list

Revision ID: d8b3f6a1c4e9
Revises: c5a9e2f7b1d3
Create Date: 2026-12-26 12:00:00.000000

"""
from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = 'd8b3f6a1c4e9'
down_revision = 'c5a9e2f7b1d3'
branch_labels = None
depends_on = None


def upgrade():
    # Empty on purpose: every category stays visible in every list
    op.create_table(
        'shoppinglist_hidden_category',
        sa.Column('shoppinglist_id', sa.Integer(), nullable=False),
        sa.Column('category_id', sa.Integer(), nullable=False),
        sa.Column('created_at', sa.DateTime(), nullable=False),
        sa.Column('updated_at', sa.DateTime(), nullable=False),
        sa.ForeignKeyConstraint(['shoppinglist_id'], ['shoppinglist.id'], name=op.f('fk_shoppinglist_hidden_category_shoppinglist_id_shoppinglist')),
        sa.ForeignKeyConstraint(['category_id'], ['category.id'], name=op.f('fk_shoppinglist_hidden_category_category_id_category')),
        sa.PrimaryKeyConstraint('shoppinglist_id', 'category_id', name=op.f('pk_shoppinglist_hidden_category')),
    )
    op.create_index(op.f('ix_shoppinglist_hidden_category_category_id'), 'shoppinglist_hidden_category', ['category_id'])


def downgrade():
    op.drop_table('shoppinglist_hidden_category')

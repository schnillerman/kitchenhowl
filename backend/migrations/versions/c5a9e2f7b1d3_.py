"""add category order per shopping list

Revision ID: c5a9e2f7b1d3
Revises: e7c4a91f2d58
Create Date: 2026-12-25 18:00:00.000000

"""
from datetime import datetime, timezone

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = 'c5a9e2f7b1d3'
down_revision = 'e7c4a91f2d58'
branch_labels = None
depends_on = None


def upgrade():
    positions = op.create_table(
        'shoppinglist_category',
        sa.Column('shoppinglist_id', sa.Integer(), nullable=False),
        sa.Column('category_id', sa.Integer(), nullable=False),
        sa.Column('ordering', sa.Integer(), nullable=False),
        sa.Column('created_at', sa.DateTime(), nullable=False),
        sa.Column('updated_at', sa.DateTime(), nullable=False),
        sa.ForeignKeyConstraint(['shoppinglist_id'], ['shoppinglist.id'], name=op.f('fk_shoppinglist_category_shoppinglist_id_shoppinglist')),
        sa.ForeignKeyConstraint(['category_id'], ['category.id'], name=op.f('fk_shoppinglist_category_category_id_category')),
        sa.PrimaryKeyConstraint('shoppinglist_id', 'category_id', name=op.f('pk_shoppinglist_category')),
    )
    op.create_index(op.f('ix_shoppinglist_category_category_id'), 'shoppinglist_category', ['category_id'])

    # Households with a manual category order keep it in all their lists
    category = sa.table(
        'category',
        sa.column('id', sa.Integer),
        sa.column('name', sa.String),
        sa.column('ordering', sa.Integer),
        sa.column('household_id', sa.Integer),
    )
    shoppinglist = sa.table(
        'shoppinglist',
        sa.column('id', sa.Integer),
        sa.column('household_id', sa.Integer),
    )
    connection = op.get_bind()
    orders = {}
    manual = set()
    for row in connection.execute(
        sa.select(category.c.id, category.c.ordering, category.c.household_id)
        .order_by(category.c.ordering, category.c.name)
    ):
        orders.setdefault(row.household_id, []).append(row.id)
        if row.ordering:
            manual.add(row.household_id)
    now = datetime.now(timezone.utc).replace(tzinfo=None)
    rows = [
        {'shoppinglist_id': row.id, 'category_id': category_id, 'ordering': position,
         'created_at': now, 'updated_at': now}
        for row in connection.execute(sa.select(shoppinglist.c.id, shoppinglist.c.household_id))
        if row.household_id in manual
        for position, category_id in enumerate(orders[row.household_id])
    ]
    if rows:
        op.bulk_insert(positions, rows)


def downgrade():
    op.drop_table('shoppinglist_category')

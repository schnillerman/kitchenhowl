"""add the Omni list of every household

Revision ID: a3c8e1f5d7b2
Revises: f4b7d2e8a1c6
Create Date: 2026-12-29 12:00:00.000000

"""
from datetime import datetime, timezone

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = 'a3c8e1f5d7b2'
down_revision = 'f4b7d2e8a1c6'
branch_labels = None
depends_on = None


def upgrade():
    with op.batch_alter_table('shoppinglist', schema=None) as batch_op:
        batch_op.add_column(sa.Column('hidden', sa.Boolean(), nullable=False, server_default=sa.false()))

    bind = op.get_bind()
    shoppinglist = sa.table(
        'shoppinglist',
        sa.column('id', sa.Integer),
        sa.column('name', sa.String),
        sa.column('ordering', sa.Integer),
        sa.column('is_default', sa.Boolean),
        sa.column('show_in_all', sa.Boolean),
        sa.column('household_id', sa.Integer),
        sa.column('created_at', sa.DateTime),
        sa.column('updated_at', sa.DateTime),
    )
    # A list shown in all lists so far becomes a normal list and keeps its name
    # and items. Only a list already called "Omni" (left by a downgrade) stays
    # the Omni list, so that upgrading again adds no second one.
    omni = {}
    for row in bind.execute(
        sa.select(shoppinglist.c.id, shoppinglist.c.name, shoppinglist.c.household_id)
        .where(shoppinglist.c.show_in_all == sa.true())
        .order_by(shoppinglist.c.id)
    ).all():
        if row.name == 'Omni' and row.household_id not in omni:
            omni[row.household_id] = row.id
        else:
            bind.execute(
                shoppinglist.update()
                .where(shoppinglist.c.id == row.id)
                .values(show_in_all=False)
            )
    # Every other household gets a new, empty Omni list at the end of its order
    now = datetime.now(timezone.utc).replace(tzinfo=None)
    households = bind.execute(sa.text('SELECT id FROM household ORDER BY id')).scalars().all()
    for household_id in households:
        if household_id in omni:
            continue
        ordering = bind.execute(
            sa.select(sa.func.coalesce(sa.func.max(shoppinglist.c.ordering), -1) + 1)
            .where(shoppinglist.c.household_id == household_id)
        ).scalar()
        bind.execute(
            shoppinglist.insert().values(
                name='Omni',
                ordering=ordering,
                is_default=False,
                show_in_all=True,
                household_id=household_id,
                created_at=now,
                updated_at=now,
            )
        )


def downgrade():
    # The Omni lists stay as normal lists shown in all lists; removed items
    # are not restored
    with op.batch_alter_table('shoppinglist', schema=None) as batch_op:
        batch_op.drop_column('hidden')

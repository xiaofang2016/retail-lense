from datetime import UTC, datetime
from unittest.mock import MagicMock

from schema.user import UserRecord
from services.user_store import DynamoUserStore


def _user(**kwargs) -> UserRecord:
    data = dict(
        user_id="u-1",
        email="mike@example.com",
        username="mikexiao",
        full_name="Mike",
        password_hash="hash",
        created_at=datetime(2026, 1, 1, tzinfo=UTC),
        is_admin=False,
    )
    data.update(kwargs)
    return UserRecord(**data)


def test_dynamo_update_does_not_put_or_write_opt_in_flags():
    store = DynamoUserStore.__new__(DynamoUserStore)
    store._users = MagicMock()

    store.update(_user(is_admin=False, login_attempts=0, notify_email=False))

    store._users.put_item.assert_not_called()
    store._users.update_item.assert_called_once()
    kwargs = store._users.update_item.call_args.kwargs
    assert kwargs["Key"] == {"user_id": "u-1"}
    names = kwargs["ExpressionAttributeNames"]
    assert "is_admin" not in names.values()
    assert "notify_email" not in names.values()
    assert "sns_email_subscription_arn" not in names.values()
    assert "phone" not in names.values()
    assert "phone_verified" not in names.values()
    assert "two_factor_enabled" not in names.values()
    assert "blocked_ips" not in names.values()

import os
import boto3

client = boto3.client("cognito-idp")


def _get_email(user_attributes):
    """Handle both flat {'email': 'x@y.com'} and Name/Value {'email': {'Name': 'email', 'Value': 'x@y.com'}}."""
    raw = user_attributes.get("email") if user_attributes else None
    if raw is None:
        return None
    if isinstance(raw, dict):
        return raw.get("Value", raw.get("value"))
    return raw


def lambda_handler(event, context):
    user_pool_id = event["userPoolId"]
    admin_group = os.environ["ADMIN_GROUP"]
    users_group = os.environ["USERS_GROUP"]
    admin_domain = (os.environ.get("ADMIN_EMAIL_DOMAIN") or "").strip()

    username = event["userName"]
    user_attributes = event.get("request", {}).get("userAttributes", {})
    email = _get_email(user_attributes)

    if admin_domain and email and email.endswith(admin_domain):
        group = admin_group
    else:
        group = users_group

    client.admin_add_user_to_group(
        UserPoolId=user_pool_id,
        Username=username,
        GroupName=group,
    )

    return event

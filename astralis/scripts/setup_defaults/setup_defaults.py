"""
Configuration script used to set up the default S3 storage destination on a
fidesplus server.

Usage:
  python setup_defaults.py storage_destination

Configures an S3 bucket as the fides default storage destination, using
`auth_method: automatic` (the pod's IAM role, no static credentials). Driven
by the required ENV vars below.
"""

import os
import sys
import requests
from requests.adapters import HTTPAdapter, Retry


# Various ENV vars we require to be set for this script
API_URL = "FIDES_ENV__API_URL"
CLIENT_ID = "FIDES_ENV__OAUTH_ROOT_CLIENT_ID"
CLIENT_SECRET = "FIDES_ENV__OAUTH_ROOT_CLIENT_SECRET"
AWS_S3_STORAGE_BUCKET = "FIDES_ENV__AWS_S3_STORAGE_BUCKET"
AWS_S3_STORAGE_REGION = "FIDES_ENV__AWS_S3_STORAGE_REGION"

# Fides defaults both to false, which leaves an access package linking out to
# presigned S3 URLs that die with the IRSA credential that signed them, about an
# hour in. Stop setting them here once fides defaults them on.
ACCESS_PACKAGE_DETAILS = {
    "enable_streaming": True,
    "enable_access_package_redirect": True,
}


def _check_required_env_vars(vars):
    """Check to see if all the provided `vars` are present in the current environment"""
    missing = [x for x in vars if x not in os.environ]
    if len(missing):
        for var in missing:
            print(f"ERROR: Missing required ENV var: {var}")
        raise SystemExit(1)


def get_auth_header(
    api_url: str,
    client_id: str,
    client_secret: str,
) -> str:
    """
    Authorize with fides via OAuth.
    Returns a valid authentication header if successful, or throws an error otherwise.
    """
    data = {
        "grant_type": "client_credentials",
        "client_id": client_id,
        "client_secret": client_secret,
    }
    url = f"{api_url}/oauth/token"
    response = requests.post(url, data=data)

    if response.ok:
        token = (response.json())["access_token"]
        if token:
            return {"Authorization": f"Bearer {token}"}

    raise RuntimeError(
        f"fides oauth login failed! response.status_code={response.status_code}, response.text={response.text}"
    )


def setup_default_storage_s3():
    print("Configuring /api/v1/storage/default to use `s3`...")
    _check_required_env_vars(
        [
            API_URL,
            CLIENT_ID,
            CLIENT_SECRET,
            AWS_S3_STORAGE_BUCKET,
            AWS_S3_STORAGE_REGION,
        ]
    )
    auth_header = get_auth_header(
        api_url=os.environ[API_URL],
        client_id=os.environ[CLIENT_ID],
        client_secret=os.environ[CLIENT_SECRET],
    )

    # Configure storage service
    url = f"{os.environ[API_URL]}/storage/default"
    details = {
        "auth_method": "automatic",
        "bucket": os.environ[AWS_S3_STORAGE_BUCKET],
        "max_retries": 0,
    }
    data = {
        "type": "s3",
        "details": {**details, **ACCESS_PACKAGE_DETAILS},
        "format": "html",
    }
    response = requests.put(headers=auth_header, url=url, json=data)
    if response.status_code == 422:
        # `StorageDetailsS3` forbids unknown keys, so a fides older than 2.87.0
        # rejects the whole payload. Retrying without the details beats leaving
        # the tenant with no storage at all.
        print(
            f"WARNING: storage config rejected with 422 ({response.text}); retrying "
            "without the access package details, which fides accepts from 2.87.0."
        )
        data["details"] = details
        response = requests.put(headers=auth_header, url=url, json=data)
    if not response.ok:
        raise RuntimeError(
            f"PUT {url} failed! response.status_code={response.status_code}, response.text={response.text}"
        )

    # Configure storage secrets. `region_name` is a storage *secret* rather than
    # a detail (`StorageDetailsS3` forbids it), and the streaming upload path
    # raises without one even under `automatic` auth. A secrets PUT replaces the
    # whole object, which is fine here: IRSA needs no other S3 secret.
    # `verify=false` because fides otherwise makes a live STS call to validate
    # the secrets: it persists them first either way, a region is not a
    # credential, and a transient AWS error there surfaces as a 500 that would
    # fail this job and the whole provision.
    url = f"{os.environ[API_URL]}/storage/default/s3/secret?verify=false"
    response = requests.put(
        headers=auth_header,
        url=url,
        json={"region_name": os.environ[AWS_S3_STORAGE_REGION]},
    )
    if response.status_code == 422:
        # `StorageSecretsS3` forbids unknown keys too, and it only grew
        # `region_name` in the same 2.87.0 GA that brought the access package
        # details above, so an older fides rejects this payload outright. There
        # is nothing to retry without here — the region is the entire request —
        # but a fides that predates the field also predates the streaming upload
        # path that needs it, so the tenant is no worse off than before. Warn
        # rather than fail the provision over a feature this fides lacks.
        print(
            f"WARNING: storage secrets rejected with 422 ({response.text}); leaving "
            "the region unset, which fides accepts from 2.87.0."
        )
    elif not response.ok:
        raise RuntimeError(
            f"PUT {url} failed! response.status_code={response.status_code}, response.text={response.text}"
        )

    # Configure storage config
    url = f"{os.environ[API_URL]}/config"
    data = {
        "storage": {
            "active_default_storage_type": "s3",
        },
    }
    response = requests.patch(headers=auth_header, url=url, json=data)
    if not response.ok:
        raise RuntimeError(
            f"PATCH {url} failed! response.status_code={response.status_code}, response.text={response.text}"
        )


def wait_for_healthy(retry_count):
    """
    Polls the Fides server repeatedly until healthy.
    """
    s = requests.Session()
    retries = Retry(total=retry_count, backoff_factor=1)
    s.mount("http://", HTTPAdapter(max_retries=retries))
    s.get(f"{os.environ[API_URL]}/plus/health")


if __name__ == "__main__":
    wait_for_healthy(retry_count=60)
    success = False

    if "storage_destination" in sys.argv:
        setup_default_storage_s3()
        success = True

    if not success:
        print("ERROR: No valid positional args provided!")
        print(__doc__)
        raise SystemExit(1)

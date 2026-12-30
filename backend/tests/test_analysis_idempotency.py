from services.analysis_store import get_analysis_store
from workers.clustering import _s3_events


def test_claim_processing_allows_only_one_worker():
    store = get_analysis_store()
    store.create(
        {
            "analysis_id": "analysis-1",
            "user_id": "user-1",
            "status": "pending",
            "k": 4,
            "s3_upload_key": "uploads/user-1/analysis-1/raw.csv",
            "s3_result_key": "",
            "error_message": None,
            "created_at": "2026-12-30T00:00:00+00:00",
            "original_filename": "raw.csv",
        }
    )

    assert store.claim_processing("analysis-1") is True
    assert store.claim_processing("analysis-1") is False

    store.release_processing("analysis-1", "temporary S3 error")
    assert store.claim_processing("analysis-1") is True


def test_eventbridge_s3_event_is_parsed():
    event = {
        "detail": {
            "bucket": {"name": "retaillen-dev"},
            "object": {"key": "uploads%2Fuser-1%2Fanalysis-1%2Fraw.csv"},
        }
    }

    assert _s3_events(event) == [("retaillen-dev", "uploads/user-1/analysis-1/raw.csv")]
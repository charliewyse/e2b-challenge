# Unit tests for the workload module. Uses a mocked Helm provider, so they run with no
# cluster and no cloud credentials (free, fast, CI-safe).

mock_provider "helm" {}

variables {
  namespace = "e2b"
  image = {
    tag = "v1.2.3"
  }
}

run "defaults_wire_through_to_release" {
  command = plan

  assert {
    condition     = helm_release.this.namespace == "e2b"
    error_message = "namespace must propagate to the Helm release"
  }

  assert {
    condition     = helm_release.this.create_namespace == true
    error_message = "create_namespace should default to true"
  }

  assert {
    condition     = helm_release.this.atomic == true
    error_message = "release must be atomic so a failed rollout rolls back"
  }

  assert {
    condition     = endswith(helm_release.this.chart, "/helm/sre-workload")
    error_message = "chart should default to the bundled local chart"
  }
}

run "image_tag_surfaces_as_app_version" {
  command = plan

  assert {
    condition     = output.app_version == "v1.2.3"
    error_message = "app_version output must equal the deployed image tag"
  }
}

run "rejects_invalid_service_type" {
  command = plan

  variables {
    service_type = "Bogus"
  }

  expect_failures = [var.service_type]
}

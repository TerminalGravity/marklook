# Cloud Run service for the web app.
terraform {
  required_version = ">= 1.8"
}

variable "region" {
  type    = string
  default = "us-west1"
}

resource "google_cloud_run_v2_service" "web" {
  name     = "web"
  location = var.region

  template {
    scaling {
      min_instance_count = 1
      max_instance_count = 8
    }
    containers {
      image = "us-docker.pkg.dev/example/web:latest"
      ports {
        container_port = 8080
      }
    }
  }
}

output "url" {
  value = google_cloud_run_v2_service.web.uri
}

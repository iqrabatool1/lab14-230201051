terraform {
  required_version = ">= 1.6.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

resource "docker_network" "app" {
  name = "${var.prefix}-net"
}

resource "docker_image" "nginx" {
  name         = var.image
  keep_locally = true
}

resource "docker_container" "web" {
  count = var.replicas

  name  = "${var.prefix}-web-${count.index}"
  image = docker_image.nginx.image_id
  env   = ["APP_TOKEN=${var.app_token}"]

  networks_advanced {
    name = docker_network.app.name
  }

  upload {
    file    = "/usr/share/nginx/html/index.html"
    content = "Hello from ${var.prefix}-web-${count.index}\n"
  }
}

resource "docker_container" "lb" {
  name     = "${var.prefix}-lb"
  image = docker_image.nginx.image_id

  networks_advanced {
    name = docker_network.app.name
  }

  ports {
    internal = 80
    external = var.lb_port
    ip       = "127.0.0.1"
  }

  upload {
    file = "/etc/nginx/conf.d/default.conf"
    content = templatefile("${path.module}/nginx.conf.tftpl", {
      backends = docker_container.web[*].name
    })
  }
}

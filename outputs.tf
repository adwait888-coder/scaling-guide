output "alb_dns_name" {
  description = "Open this address in a browser"
  value       = "http://${aws_lb.main.dns_name}"
}

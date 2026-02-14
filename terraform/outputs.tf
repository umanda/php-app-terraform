output "ec2_public_ip" {
  value = aws_instance.laravel_app.public_ip
}

output "ec2_public_dns" {
  value = aws_instance.laravel_app.public_dns
}

output "app_url" {
  value = "http://${aws_instance.laravel_app.public_dns}"
}

output "ssh_command" {
  value = "ssh -i ${var.private_key_path} ec2-user@${aws_instance.laravel_app.public_ip}"
}

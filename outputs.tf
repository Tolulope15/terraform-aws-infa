output "vpc_id" {
  value = aws_vpc.techcorp.id
}

output "alb_dns" {
  value = aws_lb.alb.dns_name
}

output "bastion_ip" {
  value = aws_instance.bastion.public_ip
}
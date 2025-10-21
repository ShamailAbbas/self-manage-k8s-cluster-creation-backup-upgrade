output "ssh_cmd_master" {
  description = "SSH command to connect to the Kubernetes master node"
  value       = "ssh -i k8s-key.pem ubuntu@${aws_instance.master.public_ip}"
}

output "ssh_cmd_workers" {
  description = "SSH commands to connect to the Kubernetes worker nodes"
  value       = [for w in aws_instance.workers : "ssh -i k8s-key.pem ubuntu@${w.public_ip}"]
}





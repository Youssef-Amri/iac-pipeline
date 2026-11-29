output "public_ip" {
  description = "IP publique de la VM Azure"
  value       = azurerm_public_ip.pip.ip_address
}

# Inventaire Ansible généré automatiquement (la clé SSH est passée par Jenkins)
resource "local_file" "ansible_inventory" {
  filename        = "${path.module}/../ansible/inventory.ini"
  file_permission = "0644"
  content         = <<-INV
    [web]
    ${azurerm_public_ip.pip.ip_address} ansible_user=${var.admin_user} ansible_ssh_common_args='-o StrictHostKeyChecking=accept-new'
  INV
}

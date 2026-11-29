variable "location" {
  description = "Région Azure (autorisée par Azure for Students)"
  default     = "spaincentral"
}
variable "vm_size" {
  description = "Taille de la VM"
  default     = "Standard_B2ats_v2"
}
variable "zone" {
  description = "Zone de disponibilité (la zone 3 est restreinte)"
  default     = "1"
}
variable "project" {
  default = "iac-pipeline"
}
variable "admin_user" {
  default = "azureuser"
}
variable "public_key_path" {
  default = "~/.ssh/iac-key.pub"
}

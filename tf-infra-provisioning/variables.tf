variable "region" {
  type    = string
  default = "eu-central-1"
}

variable "internet_cidr_block" {
  type    = string
  default = "0.0.0.0/0"
}
variable "vpc_cidr_block" {
  type    = string
  default = "10.0.0.0/16"
}

variable "public_subnet_cidr_block" {
  type    = string
  default = "10.0.1.0/24"
}
variable "private_subnet_cidr_block" {
  type    = string
  default = "10.0.2.0/24"
}
variable "db_subnet_cidr_block" {
  type    = string
  default = "10.0.3.0/24"
}
variable "my_ip" {
  type    = string
  default = "84.177.215.165/32"
}

##### the posts
variable "redis_port" {
  type    = number
  default = 6379
}
variable "postgres_port" {
  type    = number
  default = 5432
}
variable "ssh" {
  type    = number
  default = 22
}
variable "https" {
  type    = number
  default = 443
}
variable "http" {
  type    = number
  default = 80
}

######## instances
variable "instance_type" {
  type    = string
  default = "t2.micro"
}
variable "db_ami_id" {
    type = string
    default = "ami-085815175a84ffd1b"
  
}
###### key pairs

variable "bastion_key" {
  type        = string
  description = "Bastion key pair"
}
variable "vote_key" {
  type        = string
  description = "Vote-Result key pair"
}
variable "redis_key" {
  type        = string
  description = "Redis-Worker key pair"
}
variable "postgres_key" {
  type        = string
  description = "Postgres key pair"
}









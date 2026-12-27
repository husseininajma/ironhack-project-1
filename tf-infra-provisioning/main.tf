terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

####### AWS Provider
provider "aws" {
  region = var.region
}

####### VPC
resource "aws_vpc" "nj_prj_vpc" {
  cidr_block = var.vpc_cidr_block

  tags = {
    Name = "nj_prj-vpc"
  }
}
####### public subnet
resource "aws_subnet" "nj_public_subnet" {
  vpc_id     = aws_vpc.nj_prj_vpc.id
  cidr_block = var.public_subnet_cidr_block

  tags = {
    Name = "nj-public-subnet"
  }
}

resource "aws_internet_gateway" "nj_prj_igw" {
  vpc_id = aws_vpc.nj_prj_vpc.id

  tags = {
    Name = "nj-prj-igw"
  }
}

resource "aws_route_table" "nj_public_rt" {
  vpc_id = aws_vpc.nj_prj_vpc.id

  route {
    cidr_block = var.internet_cidr_block
    gateway_id = aws_internet_gateway.nj_prj_igw.id
  }

  tags = {
    Name = "nj-public-rt"
  }
}

resource "aws_route_table_association" "public_rt_assoc" {
  route_table_id = aws_route_table.nj_public_rt.id
  subnet_id      = aws_subnet.nj_public_subnet.id
}

####### private subnet 
resource "aws_subnet" "nj_private_subnet" {
  vpc_id     = aws_vpc.nj_prj_vpc.id
  cidr_block = var.private_subnet_cidr_block

  tags = {
    Name = "nj-private-subnet"
  }
}
resource "aws_eip" "nj_el_ip" {
  domain = "vpc"
}
resource "aws_nat_gateway" "nj_prj_ngw" {
  allocation_id = aws_eip.nj_el_ip.id
  subnet_id     = aws_subnet.nj_public_subnet.id

  tags = {
    Name = "nj-prj-ngw"
  }

  depends_on = [aws_internet_gateway.nj_prj_igw]
}
resource "aws_route_table" "nj_private_rt" {
  vpc_id = aws_vpc.nj_prj_vpc.id

  route {
    cidr_block     = var.internet_cidr_block
    nat_gateway_id = aws_nat_gateway.nj_prj_ngw.id
  }

  tags = {
    Name = "nj_private_rt"
  }
}

resource "aws_route_table_association" "private_rt_assoc" {
  subnet_id      = aws_subnet.nj_private_subnet.id
  route_table_id = aws_route_table.nj_private_rt.id

}

###### db subnet 
resource "aws_subnet" "nj_db_subnet" {
  vpc_id     = aws_vpc.nj_prj_vpc.id
  cidr_block = var.db_subnet_cidr_block

  tags = {
    Name = "nj_db_subnet"
  }
}

resource "aws_route_table" "nj_db_rt" {
  vpc_id = aws_vpc.nj_prj_vpc.id

  tags = {
    Name = "nj-db-rt"
  }
}

resource "aws_route_table_association" "db_rt_assoc" {
  route_table_id = aws_route_table.nj_db_rt.id
  subnet_id      = aws_subnet.nj_db_subnet.id
}


########## bastion-host-sg


resource "aws_security_group" "nj_bastion_host_sg" {
  vpc_id      = aws_vpc.nj_prj_vpc.id
  description = "allows ssh connection form my IP"
  name        = "nj-bastion-host-sg"
}

resource "aws_vpc_security_group_ingress_rule" "allow_ssh_from_myip" {
  security_group_id = aws_security_group.nj_bastion_host_sg.id
  cidr_ipv4         = var.my_ip
  ip_protocol       = "tcp"
  from_port         = var.ssh
  to_port           = var.ssh

}
resource "aws_vpc_security_group_egress_rule" "allow-ssh-to-vote-result" {
  security_group_id            = aws_security_group.nj_bastion_host_sg.id
  description                  = "allows ssh connection to vote-result host"
  referenced_security_group_id = aws_security_group.nj_vote_result_sg.id
  ip_protocol                  = "tcp"
  from_port                    = var.ssh
  to_port                      = var.ssh
}

resource "aws_vpc_security_group_egress_rule" "allow-ssh-to-redis-worker" {
  security_group_id            = aws_security_group.nj_bastion_host_sg.id
  description                  = "allows ssh connection to worker-redis host"
  referenced_security_group_id = aws_security_group.nj_redis_worker_sg.id
  ip_protocol                  = "tcp"
  from_port                    = var.ssh
  to_port                      = var.ssh
}

resource "aws_vpc_security_group_egress_rule" "allow-ssh-to-db" {
  security_group_id            = aws_security_group.nj_bastion_host_sg.id
  description                  = "allows ssh connection to postgres  host"
  referenced_security_group_id = aws_security_group.nj_postgres_sg.id
  ip_protocol                  = "tcp"
  from_port                    = var.ssh
  to_port                      = var.ssh
}

resource "aws_vpc_security_group_egress_rule" "bastion_outbound_http" {
  security_group_id = aws_security_group.nj_bastion_host_sg.id
  description       = "allows http trafic to internet"
  ip_protocol       = "tcp"
  cidr_ipv4         = var.internet_cidr_block
  from_port         = var.http
  to_port           = var.http
}

resource "aws_vpc_security_group_egress_rule" "bastion_outbound_https" {
  security_group_id = aws_security_group.nj_bastion_host_sg.id
  description       = "Allows HTTPS traffic to internet"
  ip_protocol       = "tcp"
  cidr_ipv4         = var.internet_cidr_block
  from_port         = var.https
  to_port           = var.https
}

########## vote-result-sg #######

resource "aws_security_group" "nj_vote_result_sg" {
  name   = "nj-vote-result-sg"
  vpc_id = aws_vpc.nj_prj_vpc.id
}

resource "aws_vpc_security_group_ingress_rule" "allow_ssh_from_bastion_host" {
  security_group_id            = aws_security_group.nj_vote_result_sg.id
  referenced_security_group_id = aws_security_group.nj_bastion_host_sg.id
  ip_protocol                  = "tcp"
  from_port                    = var.ssh
  to_port                      = var.ssh

}

resource "aws_vpc_security_group_ingress_rule" "vote_result_inbound_https" {
  security_group_id = aws_security_group.nj_vote_result_sg.id
  description       = "Allows HTTPS traffic from internet"
  ip_protocol       = "tcp"
  cidr_ipv4         = var.internet_cidr_block
  from_port         = var.https
  to_port           = var.https
}

resource "aws_vpc_security_group_ingress_rule" "vote_result_inbound_http" {
  security_group_id = aws_security_group.nj_vote_result_sg.id
  description       = "allows http trafic from internet"
  ip_protocol       = "tcp"
  cidr_ipv4         = var.internet_cidr_block
  from_port         = var.http
  to_port           = var.http
}

resource "aws_vpc_security_group_egress_rule" "vote_result_outbound_https" {
  security_group_id = aws_security_group.nj_vote_result_sg.id
  description       = "Allows HTTPS traffic to internet"
  ip_protocol       = "tcp"
  cidr_ipv4         = var.internet_cidr_block
  from_port         = var.https
  to_port           = var.https
}

resource "aws_vpc_security_group_egress_rule" "vote_result_outbound_http" {
  security_group_id = aws_security_group.nj_vote_result_sg.id
  description       = "allows http trafic to internet"
  ip_protocol       = "tcp"
  cidr_ipv4         = var.internet_cidr_block
  from_port         = var.http
  to_port           = var.http
}

resource "aws_vpc_security_group_egress_rule" "allow_outbound_from_redis" {
  security_group_id            = aws_security_group.nj_vote_result_sg.id
  referenced_security_group_id = aws_security_group.nj_redis_worker_sg.id
  description                  = "python vote application send/store votes to redis "
  ip_protocol                  = "tcp"
  from_port                    = var.redis_port
  to_port                      = var.redis_port

}

resource "aws_vpc_security_group_egress_rule" "allow_outbound_to_result" {
  security_group_id            = aws_security_group.nj_vote_result_sg.id
  referenced_security_group_id = aws_security_group.nj_postgres_sg.id
  description                  = "result applicaiton read votes from postgresql"
  ip_protocol                  = "tcp"
  from_port                    = var.postgres_port
  to_port                      = var.postgres_port

}

########## redis-worker-sg
resource "aws_security_group" "nj_redis_worker_sg" {
  vpc_id      = aws_vpc.nj_prj_vpc.id
  name        = "nj-redis-worker-sg"
  description = "allows ingress from vote-result-sg and egress to postgres-sg"
}



resource "aws_vpc_security_group_ingress_rule" "redis_allow_ssh_from_bastion_host" {
  security_group_id            = aws_security_group.nj_redis_worker_sg.id
  referenced_security_group_id = aws_security_group.nj_bastion_host_sg.id
  ip_protocol                  = "tcp"
  from_port                    = var.ssh
  to_port                      = var.ssh

}

resource "aws_vpc_security_group_ingress_rule" "allow_ingress_from_vote_result_sg" {
  security_group_id            = aws_security_group.nj_redis_worker_sg.id
  referenced_security_group_id = aws_security_group.nj_vote_result_sg.id
  description                  = "accept/recives votes from python application to store"
  ip_protocol                  = "tcp"
  from_port                    = var.redis_port
  to_port                      = var.redis_port

}

resource "aws_vpc_security_group_ingress_rule" "allow_self-read-in-redis" {
  security_group_id            = aws_security_group.nj_redis_worker_sg.id
  referenced_security_group_id = aws_security_group.nj_redis_worker_sg.id
  description                  = "accept/recives read access from worker"
  ip_protocol                  = "tcp"
  from_port                    = var.redis_port
  to_port                      = var.redis_port

}
resource "aws_vpc_security_group_egress_rule" "allow-self-write-to-worker" {
  security_group_id            = aws_security_group.nj_redis_worker_sg.id
  referenced_security_group_id = aws_security_group.nj_redis_worker_sg.id
  description                  = "allows writes to worker"
  ip_protocol                  = "tcp"
  from_port                    = var.redis_port
  to_port                      = var.redis_port
}

resource "aws_vpc_security_group_egress_rule" "redis_worker_outbound_http" {
  security_group_id = aws_security_group.nj_redis_worker_sg.id
  description       = "allows http trafic to internet"
  ip_protocol       = "tcp"
  cidr_ipv4         = var.internet_cidr_block
  from_port         = var.http
  to_port           = var.http
}

resource "aws_vpc_security_group_egress_rule" "redis_worker_outbound_https" {
  security_group_id = aws_security_group.nj_redis_worker_sg.id
  description       = "Allows https traffic to internet"
  ip_protocol       = "tcp"
  cidr_ipv4         = var.internet_cidr_block
  from_port         = var.https
  to_port           = var.https
}


resource "aws_vpc_security_group_egress_rule" "allow_form_5432" {
  security_group_id            = aws_security_group.nj_redis_worker_sg.id
  referenced_security_group_id = aws_security_group.nj_postgres_sg.id
  description                  = "worker writes/sends data to postgres"
  ip_protocol                  = "tcp"
  from_port                    = var.postgres_port
  to_port                      = var.postgres_port

}

########## postgres-sg
resource "aws_security_group" "nj_postgres_sg" {
  vpc_id = aws_vpc.nj_prj_vpc.id
  name   = "nj-postgres-sg"
}

resource "aws_vpc_security_group_ingress_rule" "allow_read_form_result" {
  security_group_id            = aws_security_group.nj_postgres_sg.id
  referenced_security_group_id = aws_security_group.nj_vote_result_sg.id
  description                  = "allow result to read votes form postgres"
  ip_protocol                  = "tcp"
  from_port                    = var.postgres_port
  to_port                      = var.postgres_port

}

resource "aws_vpc_security_group_ingress_rule" "allow_write_from_worker" {
  security_group_id            = aws_security_group.nj_postgres_sg.id
  referenced_security_group_id = aws_security_group.nj_redis_worker_sg.id
  ip_protocol                  = "tcp"
  description                  = "allow worker to write votes to postgresql"
  from_port                    = var.postgres_port
  to_port                      = var.postgres_port
}
resource "aws_vpc_security_group_egress_rule" "postgres_outbound_http" {
  security_group_id = aws_security_group.nj_postgres_sg.id
  description       = "allows http trafic to internet"
  ip_protocol       = "tcp"
  cidr_ipv4         = var.internet_cidr_block
  from_port         = var.http
  to_port           = var.http
}

resource "aws_vpc_security_group_egress_rule" "postgres_outbound_https" {
  security_group_id = aws_security_group.nj_postgres_sg.id
  description       = "Allows https traffic to internet"
  ip_protocol       = "tcp"
  cidr_ipv4         = var.internet_cidr_block
  from_port         = var.https
  to_port           = var.https
}
resource "aws_vpc_security_group_ingress_rule" "db_allows_ssh_from_bastion_host" {
  security_group_id = aws_security_group.nj_postgres_sg.id
  referenced_security_group_id = aws_security_group.nj_bastion_host_sg.id
  description       = "Allows ssh from bastion host"
  ip_protocol       = "tcp"
  from_port         = var.ssh
  to_port           = var.ssh

}

########## bastion host

resource "aws_instance" "nj_bastion_host" {
  ami                         = data.aws_ami.ubuntu_ami.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.nj_public_subnet.id
  key_name                    = var.bastion_key
  associate_public_ip_address = true

  vpc_security_group_ids = [
    aws_security_group.nj_bastion_host_sg.id,
  ]

  tags = {
    Name = "nj-bastion-host"
  }

}
####### vote-result host
resource "aws_instance" "nj_vote_result_host" {
  ami                         = data.aws_ami.ubuntu_ami.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.nj_public_subnet.id
  associate_public_ip_address = true
  key_name                    = var.vote_key

  vpc_security_group_ids = [
    aws_security_group.nj_vote_result_sg.id
  ]

  tags = {
    Name = "nj-vote-result-host"
  }
}

######## redis worker host
resource "aws_instance" "nj_redis_worker_host" {
  ami           = data.aws_ami.ubuntu_ami.id
  instance_type = var.instance_type
  subnet_id     = aws_subnet.nj_private_subnet.id
  key_name      = var.redis_key

  vpc_security_group_ids = [
    aws_security_group.nj_redis_worker_sg.id
  ]

  tags = {
    Name = "nj-redis-worker-host"
  }

}

######## db host
resource "aws_instance" "nj_postgres_host" {
  ami           = var.db_ami_id
  instance_type = var.instance_type
  subnet_id     = aws_subnet.nj_db_subnet.id
  key_name      = var.postgres_key
  vpc_security_group_ids = [
    aws_security_group.nj_postgres_sg.id
  ]

  tags = {
    Name = "nj-postgres-host"
  }
}
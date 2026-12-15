resource "aws_ecr_repository" "match" {
  name                 = "match-ecr"
  image_tag_mutability = "MUTABLE"
  force_delete         = true
}

resource "aws_ecr_repository" "stress" {
  name                 = "stress-ecr"
  image_tag_mutability = "MUTABLE"
  force_delete         = true
}

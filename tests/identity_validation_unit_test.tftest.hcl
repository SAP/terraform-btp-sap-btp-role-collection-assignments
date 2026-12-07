mock_provider "btp" {}

variables {
  subaccount_id     = "5cb53b0d-a5fc-44db-955e-9a72488fed74"
  default_origin_id = "sap.custom"
  role_collection_assignments_by_group = [{
    role_collection_name = "Subaccount Viewer"
    group_names          = ["viewers"]
  }]
  role_collection_assignments_by_user = [{
    role_collection_name = "Subaccount Viewer"
    user_names           = ["alice@example.com"]
  }]
}

run "group_empty_name_fails" {
  command = plan
  variables {
    role_collection_assignments_by_group = [{
      role_collection_name = "Subaccount Viewer"
      group_names          = [""]
    }]
  }
  expect_failures = [var.role_collection_assignments_by_group]
}

run "group_null_name_fails" {
  command = plan
  variables {
    role_collection_assignments_by_group = [{
      role_collection_name = "Subaccount Viewer"
      group_names          = [null]
    }]
  }
  expect_failures = [var.role_collection_assignments_by_group]
}

run "group_empty_role_collection_fails" {
  command = plan
  variables {
    role_collection_assignments_by_group = [{
      role_collection_name = ""
      group_names          = ["viewers"]
    }]
  }
  expect_failures = [var.role_collection_assignments_by_group]
}

run "group_null_role_collection_fails" {
  command = plan
  variables {
    role_collection_assignments_by_group = [{
      role_collection_name = null
      group_names          = ["viewers"]
    }]
  }
  expect_failures = [var.role_collection_assignments_by_group]
}

run "group_empty_default_origin_fails_when_used" {
  command = plan
  variables {
    default_origin_id                   = ""
    role_collection_assignments_by_user = []
  }
  expect_failures = [var.role_collection_assignments_by_group]
}

run "user_empty_name_fails" {
  command = plan
  variables {
    role_collection_assignments_by_user = [{
      role_collection_name = "Subaccount Viewer"
      user_names           = [""]
    }]
  }
  expect_failures = [var.role_collection_assignments_by_user]
}

run "user_null_name_fails" {
  command = plan
  variables {
    role_collection_assignments_by_user = [{
      role_collection_name = "Subaccount Viewer"
      user_names           = [null]
    }]
  }
  expect_failures = [var.role_collection_assignments_by_user]
}

run "user_empty_role_collection_fails" {
  command = plan
  variables {
    role_collection_assignments_by_user = [{
      role_collection_name = ""
      user_names           = ["alice@example.com"]
    }]
  }
  expect_failures = [var.role_collection_assignments_by_user]
}

run "user_null_role_collection_fails" {
  command = plan
  variables {
    role_collection_assignments_by_user = [{
      role_collection_name = null
      user_names           = ["alice@example.com"]
    }]
  }
  expect_failures = [var.role_collection_assignments_by_user]
}

run "user_empty_default_origin_fails_when_used" {
  command = plan
  variables {
    default_origin_id                    = ""
    role_collection_assignments_by_group = []
  }
  expect_failures = [var.role_collection_assignments_by_user]
}


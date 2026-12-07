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

run "whitespace_only_values_keep_existing_behavior" {
  command = plan
  variables {
    default_origin_id = "sap.custom"
    role_collection_assignments_by_group = [{
      role_collection_name = " "
      origin_id            = " "
      group_names          = [" "]
    }]
    role_collection_assignments_by_user = [{
      role_collection_name = " "
      origin_id            = " "
      user_names           = [" "]
    }]
  }
  assert {
    condition = (
      btp_subaccount_role_collection_assignment.by_group["______ "].group_name == " " &&
      btp_subaccount_role_collection_assignment.by_group["______ "].role_collection_name == " " &&
      btp_subaccount_role_collection_assignment.by_group["______ "].origin == " " &&
      btp_subaccount_role_collection_assignment.by_user["______ "].user_name == " " &&
      btp_subaccount_role_collection_assignment.by_user["______ "].role_collection_name == " " &&
      btp_subaccount_role_collection_assignment.by_user["______ "].origin == " "
    )
    error_message = "Whitespace-only names and origins must retain their values and resource addresses."
  }
}

run "whitespace_only_default_origin_keeps_existing_behavior" {
  command = plan
  variables {
    default_origin_id = " "
  }
  assert {
    condition = (
      btp_subaccount_role_collection_assignment.by_group["Subaccount_Viewer__viewers__ "].origin == " " &&
      btp_subaccount_role_collection_assignment.by_user["Subaccount_Viewer__alice_at_example_com__ "].origin == " "
    )
    error_message = "Whitespace-only default origins must retain their values and resource addresses."
  }
}

run "empty_origin_overrides_keep_default_fallback" {
  command = plan
  variables {
    role_collection_assignments_by_group = [{
      role_collection_name = "Subaccount Viewer"
      origin_id            = ""
      group_names          = ["viewers"]
    }]
    role_collection_assignments_by_user = [{
      role_collection_name = "Subaccount Viewer"
      origin_id            = ""
      user_names           = ["alice@example.com"]
    }]
  }
  assert {
    condition = (
      btp_subaccount_role_collection_assignment.by_group["Subaccount_Viewer__viewers__sap_custom"].origin == "sap.custom" &&
      btp_subaccount_role_collection_assignment.by_user["Subaccount_Viewer__alice_at_example_com__sap_custom"].origin == "sap.custom"
    )
    error_message = "Empty origins must keep using the default without changing resource addresses."
  }
}

run "identity_values_and_addresses_are_preserved" {
  command = plan
  variables {
    default_origin_id = " \t"
    role_collection_assignments_by_group = [{
      role_collection_name = " Custom Rôle / Viewer "
      origin_id            = "custom-idp.example"
      group_names          = [" Équipe / Ops+ "]
    }]
    role_collection_assignments_by_user = [{
      role_collection_name = " Custom Rôle / Viewer "
      origin_id            = "custom-idp.example"
      user_names           = [" Simple User "]
    }]
  }
  assert {
    condition = (
      btp_subaccount_role_collection_assignment.by_group["_Custom_Rôle_/_Viewer____Équipe_/_Ops+___custom-idp_example"].group_name == " Équipe / Ops+ "
    )
    error_message = "Group names must reach the provider unchanged."
  }
  assert {
    condition = (
      btp_subaccount_role_collection_assignment.by_user["_Custom_Rôle_/_Viewer____Simple_User___custom-idp_example"].user_name == " Simple User " &&
      btp_subaccount_role_collection_assignment.by_user["_Custom_Rôle_/_Viewer____Simple_User___custom-idp_example"].role_collection_name == " Custom Rôle / Viewer "
    )
    error_message = "Usernames and role names must reach the provider unchanged."
  }
}

run "empty_per_entry_lists_remain_noops" {
  command = plan
  variables {
    default_origin_id = ""
    role_collection_assignments_by_group = [{
      role_collection_name = ""
      group_names          = []
    }]
    role_collection_assignments_by_user = [{
      role_collection_name = ""
      user_names           = []
    }]
  }
  assert {
    condition     = output.assignments_by_group_count == 0 && output.assignments_by_user_count == 0
    error_message = "Empty per-entry lists must remain valid and create no assignments."
  }
}

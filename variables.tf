variable "subaccount_id" {
  description = "The ID of the subaccount."
  type        = string
}

variable "role_collection_assignments_by_group" {
  description = "List of role collection assignments. Each entry defines a role collection and the groups to assign to it."
  type = list(object({
    role_collection_name = string
    origin_id            = optional(string)
    group_names          = list(string)
  }))
  default = []

  validation {
    condition     = length(var.role_collection_assignments_by_group) > 0 || length(var.role_collection_assignments_by_user) > 0
    error_message = "At least one of 'role_collection_assignments_by_group' or 'role_collection_assignments_by_user' must be provided and non-empty."
  }

  validation {
    condition = alltrue([
      for rc in var.role_collection_assignments_by_group : rc.origin_id != null
    ]) || var.default_origin_id != null || length(var.role_collection_assignments_by_group) == 0
    error_message = "Either every role collection assignment by group name must have an origin_id, or default_origin_id must be provided."
  }

  validation {
    condition = alltrue(flatten([
      for rc in var.role_collection_assignments_by_group : [
        for group in rc.group_names : try(length(rc.role_collection_name) > 0 && length(group) > 0, false)
      ]
    ]))
    error_message = "Group assignments must have non-null, non-empty role_collection_name and group_names values."
  }

  validation {
    condition = alltrue([
      for rc in var.role_collection_assignments_by_group :
      length(rc.group_names) == 0 || try(length(coalesce(rc.origin_id, var.default_origin_id)) > 0, false)
    ])
    error_message = "Group assignments must resolve to a non-empty origin_id or default_origin_id."
  }
}

variable "role_collection_assignments_by_user" {
  description = "List of role collection assignments. Each entry defines a role collection and the users to assign to it."
  type = list(object({
    role_collection_name = string
    origin_id            = optional(string)
    user_names           = list(string)
  }))
  default = []

  validation {
    condition = alltrue([
      for rc in var.role_collection_assignments_by_user : rc.origin_id != null
    ]) || var.default_origin_id != null || length(var.role_collection_assignments_by_user) == 0
    error_message = "Either every role collection assignment by user name must have an origin_id, or default_origin_id must be provided."
  }

  validation {
    condition = alltrue(flatten([
      for rc in var.role_collection_assignments_by_user : [
        for user in rc.user_names : try(length(rc.role_collection_name) > 0 && length(user) > 0, false)
      ]
    ]))
    error_message = "User assignments must have non-null, non-empty role_collection_name and user_names values."
  }

  validation {
    condition = alltrue([
      for rc in var.role_collection_assignments_by_user :
      length(rc.user_names) == 0 || try(length(coalesce(rc.origin_id, var.default_origin_id)) > 0, false)
    ])
    error_message = "User assignments must resolve to a non-empty origin_id or default_origin_id."
  }
}

variable "default_origin_id" {
  description = "The default origin ID used when no specific origin ID is provided in a role collection assignment."
  type        = string
  default     = null
}

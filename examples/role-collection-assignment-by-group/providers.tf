provider "btp" {
  globalaccount = var.globalaccount_subdomain
  idp           = var.idp
  # All provider authentication methods are supported. For automation, prefer
  # short-lived JWT assertions or managed X.509 certificates. Keep secrets out of source control.
  # See ../../README.md#authentication-and-security for configuration guidance.
}

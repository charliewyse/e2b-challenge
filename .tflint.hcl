config {
  # Lint module call blocks too, not just the root.
  call_module_type = "all"
}

plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

# Test values for reference (committed: names and ids only, no secrets).
# This module has no provider block (decided 17 Dec 2026), so it is not run from here: it is tested through
# liraspaces-dev, which reads the runbook from liraspaces-dev/runbooks/set-postgresql-state.ps1.
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

# A runbook that only writes a line, to try the account on its own.
runbooks = {
  hello = {
    description = "Writes one line."
    content     = "Write-Output 'hello from the automation account'"
  }
}

# 09:00 IST, Monday to Friday.
schedules = {
  weekday = {
    frequency = "Week"
    time      = "09:00"
    week_days = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]
  }
}

job_schedules = {
  hello = {
    runbook  = "hello"
    schedule = "weekday"
  }
}

# tags is passed by the calling root (see liraspaces-dev).

# AWS created this monitor automatically when Cost Explorer was first used. Importing it keeps a
# single monitor under code instead of adding a duplicate. Cost anomaly detection has no charge.
import {
  to = aws_ce_anomaly_monitor.services
  id = var.anomaly_monitor_arn
}

resource "aws_ce_anomaly_monitor" "services" {
  name              = "Default-Services-Monitor"
  monitor_type      = "DIMENSIONAL"
  monitor_dimension = "SERVICE"
}

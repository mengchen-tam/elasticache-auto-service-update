# ElastiCache Automatic Service Update Solution

An automated ElastiCache service update solution based on EventBridge Scheduler + Lambda, with SNS notification support, designed for AWS China regions.

## Architecture

```
EventBridge Scheduler (Cron) → Lambda Function → ElastiCache API
                                      ↓
                               1. describe-service-updates
                               2. describe-update-actions  
                               3. batch-apply-update-action
                                      ↓
                               SNS Notifications (Optional)
```

## Key Features

- ✅ **Auto Discovery**: Automatically retrieves the latest available service updates
- ✅ **Smart Filtering**: Automatically identifies clusters and replication groups that need updates
- ✅ **Batch Application**: Applies updates to all eligible resources at once
- ✅ **Flexible Scheduling**: Supports custom cron expressions
- ✅ **Pre-notification**: Optional 24-hour advance notifications
- ✅ **Result Notifications**: Sends execution results after updates complete
- ✅ **China Region Support**: Fully compatible with AWS China regions
- ✅ **Minimal Components**: Uses only EventBridge Scheduler + Lambda

## Parameters

| Parameter | Default | Description |
|-----------|---------|-------------|
| **ScheduleMinutes** | 0 | Cron expression minutes (0-59) |
| **ScheduleHours** | 2 | Cron expression hours (0-23) |
| **ScheduleDayOfMonth** | 1 | Cron expression day of month (1-31) |
| **EnableSchedule** | true | Enable automatic scheduling. If false, can only trigger manually |
| **SnsTopicArn** | empty | SNS Topic ARN for result notifications |
| **EnablePreNotification** | false | Enable pre-notification. Requires SNS, sends notification 24 hours before at 2 PM |

## Quick Start

### 1. Basic Deployment (No Notifications)

```bash
# Deploy with scheduling enabled (runs on 1st day of month at 2 AM)
./deploy.sh deploy 0 2 1 true

# Deploy without scheduling (testing only)
./deploy.sh deploy 0 2 1 false
```

### 2. Deployment with SNS Notifications

```bash
# Create SNS topic
aws sns create-topic --name elasticache-updates --region cn-northwest-1

# Get topic ARN
SNS_ARN=$(aws sns list-topics --region cn-northwest-1 --query 'Topics[?contains(TopicArn,`elasticache-updates`)].TopicArn' --output text)

# Deploy with full functionality (including pre-notification)
./deploy.sh deploy 0 2 1 true $SNS_ARN true

# Subscribe to email notifications
aws sns subscribe --topic-arn $SNS_ARN --protocol email --notification-endpoint your-email@example.com --region cn-northwest-1
```

### 3. Testing

```bash
# Test main update functionality
./deploy.sh test

# Test pre-notification functionality (requires pre-notification enabled)
./deploy.sh test-notification
```

## Notification Features

### Pre-notification
- **Timing**: 24 hours before main update at 2 PM
- **Trigger Condition**: EnablePreNotification=true AND SNS configured
- **Content**: Patch name, severity, list of clusters to be updated
- **Example**: If main update is on 15th at 2 AM, pre-notification sends on 14th at 2 PM

### Result Notification
- **Timing**: Immediately after update execution completes
- **Trigger Condition**: SNS Topic ARN configured
- **Types**: Success, Warning (partial failure), Error, Info

## Scheduling Behavior

### EnableSchedule Parameter
- **true**: Schedule runs normally, automatically executes updates on time
- **false**: Schedule is disabled, can only trigger manually via Lambda console or CLI

### Use Cases
- **Production**: EnableSchedule=true, EnablePreNotification=true
- **Testing**: EnableSchedule=false, EnablePreNotification=false
- **Result-only notifications**: EnableSchedule=true, EnablePreNotification=false

## Required Permissions

Lambda function requires:
- **ElastiCache permissions**: DescribeServiceUpdates, DescribeUpdateActions, BatchApplyUpdateAction
- **SNS permissions** (if notifications enabled): sns:Publish

## Important Notes

### About Service Updates
- Service updates are cumulative - missed updates are included in subsequent updates
- Security-type updates belong to the cumulative category
- Each update has an `AutoUpdateAfterRecommendedApplyByDate` attribute that determines automatic application

### Best Practices
1. Test in a development environment first
2. Schedule during low-traffic periods
3. Configure SNS notifications for timely status updates
4. Monitor CloudWatch logs to confirm execution results

## Troubleshooting

### Common Issues
1. **Deployment failure**: Check AWS credentials and permissions
2. **Lambda execution failure**: Review CloudWatch logs
3. **SNS notifications not received**: Verify topic ARN and subscription status
4. **No available updates**: Normal condition, indicates clusters are up-to-date

## File Structure

```
ec-service-update/
├── README.md                           # Chinese documentation
├── README-EN.md                        # English documentation
├── elasticache-service-update-summary.md  # Core concepts summary
├── elasticache-auto-update-v2.yaml    # CloudFormation template
├── deploy.sh                          # Deployment script
├── lambda_function.py                 # Lambda function code
└── test_lambda.py                     # Local testing script
```

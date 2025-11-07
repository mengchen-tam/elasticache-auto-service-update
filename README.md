# ElastiCache 自动服务更新方案

基于EventBridge Scheduler + Lambda的ElastiCache服务更新自动化方案，支持SNS通知，适用于AWS中国区域。

## 方案架构

```
EventBridge Scheduler (Cron) → Lambda Function → ElastiCache API
                                      ↓
                               1. describe-service-updates
                               2. describe-update-actions  
                               3. batch-apply-update-action
                                      ↓
                               SNS通知 (可选)
```

## 核心特性

- ✅ **自动发现**: 自动获取最新的可用服务更新
- ✅ **智能筛选**: 自动识别需要更新的集群和复制组
- ✅ **批量应用**: 一次性应用更新到所有符合条件的资源
- ✅ **灵活调度**: 支持自定义cron表达式
- ✅ **预通知功能**: 可选择提前24小时发送通知
- ✅ **结果通知**: 更新完成后发送执行结果
- ✅ **中国区支持**: 完全适配AWS中国区域
- ✅ **最小组件**: 仅使用EventBridge Scheduler + Lambda

## 参数说明

| 参数 | 默认值 | 描述 |
|------|--------|------|
| **ScheduleMinutes** | 0 | Cron表达式分钟 (0-59) |
| **ScheduleHours** | 2 | Cron表达式小时 (0-23) |
| **ScheduleDayOfMonth** | 1 | Cron表达式日期 (1-31) |
| **EnableSchedule** | true | 启用自动调度。false时只能手动触发 |
| **SnsTopicArn** | 空 | SNS主题ARN，用于结果通知 |
| **EnablePreNotification** | false | 启用预通知。需要配置SNS，提前24小时中午2点发送 |

## 快速开始

### 1. 基本部署（无通知）

```bash
# 部署并启用调度（每月1日凌晨2点执行）
./deploy.sh deploy 0 2 1 true

# 部署但不启用调度（仅测试）
./deploy.sh deploy 0 2 1 false
```

### 2. 带SNS通知的部署

```bash
# 创建SNS主题
aws sns create-topic --name elasticache-updates --region cn-northwest-1

# 获取主题ARN
SNS_ARN=$(aws sns list-topics --region cn-northwest-1 --query 'Topics[?contains(TopicArn,`elasticache-updates`)].TopicArn' --output text)

# 部署完整功能（包含预通知）
./deploy.sh deploy 0 2 1 true $SNS_ARN true

# 订阅邮件通知
aws sns subscribe --topic-arn $SNS_ARN --protocol email --notification-endpoint your-email@example.com --region cn-northwest-1
```

### 3. 测试功能

```bash
# 测试主更新功能
./deploy.sh test

# 测试预通知功能（需要启用预通知）
./deploy.sh test-notification
```

## 通知功能详解

### 预通知
- **触发时间**: 主更新前24小时的中午2点
- **触发条件**: EnablePreNotification=true 且配置了SNS
- **通知内容**: 补丁名称、严重性、待更新集群列表
- **示例**: 如果主更新在15日凌晨2点，预通知在14日中午2点发送

### 结果通知
- **触发时间**: 更新执行完成后立即发送
- **触发条件**: 配置了SNS主题ARN
- **通知类型**: 成功、警告（部分失败）、错误、信息

## 调度行为说明

### EnableSchedule参数作用
- **true**: 调度正常运行，按时自动执行更新
- **false**: 调度被禁用，只能通过Lambda控制台或CLI手动触发

### 使用场景
- **生产环境**: EnableSchedule=true, EnablePreNotification=true
- **测试环境**: EnableSchedule=false, EnablePreNotification=false
- **仅结果通知**: EnableSchedule=true, EnablePreNotification=false

## 权限说明

Lambda函数需要以下权限：
- **ElastiCache权限**: DescribeServiceUpdates, DescribeUpdateActions, BatchApplyUpdateAction
- **SNS权限** (如果启用通知): sns:Publish

## 注意事项

### 关于服务更新
- 服务更新是累积的，错过的更新会包含在后续更新中
- 安全类型更新属于累积类别
- 每个更新都有 `AutoUpdateAfterRecommendedApplyByDate` 属性决定是否自动应用

### 最佳实践
1. 建议先在测试环境验证
2. 选择业务低峰期执行
3. 配置SNS通知以便及时了解更新状态
4. 监控CloudWatch日志确认执行结果

## 故障排除

### 常见问题
1. **部署失败**: 检查AWS凭证和权限
2. **Lambda执行失败**: 查看CloudWatch日志
3. **SNS通知未收到**: 检查主题ARN和订阅状态
4. **没有可用更新**: 正常情况，表示集群都是最新的

## 文件结构

```
ec-service-update/
├── README.md                           # 中文文档
├── README-EN.md                        # 英文文档
├── elasticache-service-update-summary.md  # 核心要点总结
├── elasticache-auto-update-v2.yaml    # CloudFormation模板
├── deploy.sh                          # 部署脚本
├── lambda_function.py                 # Lambda函数代码
└── test_lambda.py                     # 本地测试脚本
```

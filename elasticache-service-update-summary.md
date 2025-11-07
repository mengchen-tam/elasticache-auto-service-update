# ElastiCache Service Update 核心要点

## 自动更新机制
- 每个service update都有`AutoUpdateAfterRecommendedApplyByDate`属性，决定是否在推荐日期后自动应用
- 值为"yes"：会在维护窗口自动应用
- 值为"no"：可以选择不应用

## 更新严重性级别
- **Critical**: 建议14天内应用
- **Important**: 建议30天内应用  
- **Medium**: 建议60天内应用
- **Low**: 建议90天内应用

## 累积更新特性
- Service updates是累积的
- 错过的更新会包含在下一个更新中
- 安全类型更新属于累积类别

## 灵活性设计
- AWS设计目的是给客户应用更新的灵活性
- 可以根据业务节奏控制更新时机
- 在关键业务事件期间可以延迟更新

## 合规要求
- HIPAA、PCI、FedRAMP合规集群必须在推荐日期前应用更新
- 通过"Service Update SLA Met"属性跟踪合规状态

## 官方文档依据
- 所有信息均来自AWS官方文档
- 主要参考：Self-Service-Updates.html 和 elasticache-maintenance页面

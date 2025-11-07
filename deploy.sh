#!/bin/bash

# ElastiCache自动更新方案部署脚本（支持SNS通知）
# 适用于中国区域

set -e

STACK_NAME="elasticache-auto-update"
REGION="cn-north-1"  # 中国北京区域
TEMPLATE_FILE="elasticache-auto-update-v2.yaml"

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 检查AWS CLI配置
check_aws_config() {
    print_info "检查AWS CLI配置..."
    
    if ! aws sts get-caller-identity --region $REGION >/dev/null 2>&1; then
        print_error "AWS CLI未正确配置或无权限访问 $REGION 区域"
        print_info "请确保已配置AWS凭证并有权限访问中国区域"
        exit 1
    fi
    
    ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text --region $REGION)
    print_info "当前账户ID: $ACCOUNT_ID"
}

# 部署CloudFormation栈
deploy_stack() {
    local minutes=${1:-0}
    local hours=${2:-2}
    local day_of_month=${3:-1}
    local enable_schedule=${4:-true}
    local sns_topic_arn=${5:-""}
    local enable_pre_notification=${6:-false}
    
    print_info "部署CloudFormation栈..."
    print_info "Cron参数: 分钟=$minutes, 小时=$hours, 日期=$day_of_month"
    print_info "启用调度: $enable_schedule"
    print_info "启用预通知: $enable_pre_notification"
    
    if [ -n "$sns_topic_arn" ]; then
        print_info "SNS主题: $sns_topic_arn"
        if [ "$enable_pre_notification" = "true" ]; then
            print_info "将启用预通知功能（提前24小时中午2点发送通知）"
        else
            print_info "仅启用结果通知功能"
        fi
    else
        print_info "未配置SNS主题，不发送通知"
    fi
    
    aws cloudformation deploy \
        --template-file $TEMPLATE_FILE \
        --stack-name $STACK_NAME \
        --region $REGION \
        --capabilities CAPABILITY_NAMED_IAM \
        --parameter-overrides \
            ScheduleMinutes=$minutes \
            ScheduleHours=$hours \
            ScheduleDayOfMonth=$day_of_month \
            EnableSchedule=$enable_schedule \
            SnsTopicArn="$sns_topic_arn" \
            EnablePreNotification=$enable_pre_notification
    
    if [ $? -eq 0 ]; then
        print_info "CloudFormation栈部署成功!"
        show_outputs
    else
        print_error "CloudFormation栈部署失败"
        exit 1
    fi
}

# 显示栈输出
show_outputs() {
    print_info "获取栈输出信息..."
    
    aws cloudformation describe-stacks \
        --stack-name $STACK_NAME \
        --region $REGION \
        --query 'Stacks[0].Outputs[*].[OutputKey,OutputValue]' \
        --output table
}

# 测试Lambda函数
test_lambda() {
    print_info "测试Lambda函数..."
    
    FUNCTION_NAME=$(aws cloudformation describe-stacks \
        --stack-name $STACK_NAME \
        --region $REGION \
        --query 'Stacks[0].Outputs[?OutputKey==`LambdaFunctionArn`].OutputValue' \
        --output text | cut -d':' -f7)
    
    if [ -z "$FUNCTION_NAME" ]; then
        print_error "无法获取Lambda函数名称"
        exit 1
    fi
    
    print_info "调用Lambda函数: $FUNCTION_NAME"
    
    aws lambda invoke \
        --function-name $FUNCTION_NAME \
        --region $REGION \
        --payload '{}' \
        response.json
    
    print_info "Lambda响应:"
    cat response.json | jq .
    rm -f response.json
}

# 测试预通知功能
test_pre_notification() {
    print_info "测试预通知功能..."
    
    FUNCTION_NAME=$(aws cloudformation describe-stacks \
        --stack-name $STACK_NAME \
        --region $REGION \
        --query 'Stacks[0].Outputs[?OutputKey==`LambdaFunctionArn`].OutputValue' \
        --output text | cut -d':' -f7)
    
    if [ -z "$FUNCTION_NAME" ]; then
        print_error "无法获取Lambda函数名称"
        exit 1
    fi
    
    print_info "调用预通知功能: $FUNCTION_NAME"
    
    aws lambda invoke \
        --function-name $FUNCTION_NAME \
        --region $REGION \
        --payload '{"pre_notification": true}' \
        response.json
    
    print_info "预通知响应:"
    cat response.json | jq .
    rm -f response.json
}

# 删除栈
delete_stack() {
    print_warn "删除CloudFormation栈..."
    
    aws cloudformation delete-stack \
        --stack-name $STACK_NAME \
        --region $REGION
    
    print_info "栈删除请求已提交，请等待删除完成"
}

# 显示帮助信息
show_help() {
    echo "ElastiCache自动更新方案部署脚本（支持SNS通知）"
    echo ""
    echo "用法:"
    echo "  $0 deploy [minutes] [hours] [day_of_month] [enable_schedule] [sns_topic_arn] [enable_pre_notification]"
    echo "  $0 test"
    echo "  $0 test-notification"
    echo "  $0 delete"
    echo "  $0 outputs"
    echo ""
    echo "示例:"
    echo "  # 基本部署（无通知）"
    echo "  $0 deploy 30 2 15 true"
    echo ""
    echo "  # 带结果通知的部署"
    echo "  $0 deploy 30 2 15 true arn:aws-cn:sns:cn-northwest-1:123456789012:my-topic"
    echo ""
    echo "  # 完整功能部署（包含预通知）"
    echo "  $0 deploy 30 2 15 true arn:aws-cn:sns:cn-northwest-1:123456789012:my-topic true"
    echo ""
    echo "  # 测试功能"
    echo "  $0 test                   # 测试主更新功能"
    echo "  $0 test-notification      # 测试预通知功能"
    echo "  $0 delete                 # 删除栈"
    echo ""
    echo "参数说明:"
    echo "  minutes: 0-59 (Cron分钟)"
    echo "  hours: 0-23 (Cron小时)"
    echo "  day_of_month: 1-31 (Cron日期)"
    echo "  enable_schedule: true/false (是否启用调度)"
    echo "  sns_topic_arn: SNS主题ARN (可选)"
    echo "  enable_pre_notification: true/false (是否启用预通知，需要SNS)"
    echo ""
    echo "通知功能:"
    echo "  - 结果通知: 配置SNS主题后自动启用"
    echo "  - 预通知: 需要同时配置SNS和enable_pre_notification=true"
    echo "  - 预通知时间: 主更新前24小时的中午2点发送"
    echo ""
}

# 主逻辑
case "${1:-help}" in
    "deploy")
        check_aws_config
        deploy_stack "${2:-0}" "${3:-2}" "${4:-1}" "${5:-true}" "${6:-}" "${7:-false}"
        ;;
    "test")
        check_aws_config
        test_lambda
        ;;
    "test-notification")
        check_aws_config
        test_pre_notification
        ;;
    "delete")
        check_aws_config
        delete_stack
        ;;
    "outputs")
        check_aws_config
        show_outputs
        ;;
    "help"|*)
        show_help
        ;;
esac

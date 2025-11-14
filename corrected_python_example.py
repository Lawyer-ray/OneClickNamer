from pathlib import Path 
from openai import OpenAI 

client = OpenAI( 
    api_key="sk-UEXw4AKnSmhouA3MhsTGpqdmqKIIn9OvQwfHOnU4UHRvm3cO", 
    base_url="https://api.moonshot.cn/v1", 
) 

# 上传文件
file_object = client.files.create(
    file=Path("/Users/huangsong21/Downloads/Coding/back-end/AutoLaw/autoLawSuit/王持松_交纳诉讼费用通知书.pdf"), 
    purpose="file-extract"
) 

# 获取文件内容
file_content = client.files.content(file_id=file_object.id).text 

# 正确的消息结构
messages = [
    {
        "role": "system",
        "content": "我是一个专业的法律文件命名助手。"
    },
    {
        "role": "user", 
        "content": f"""
文件内容：{file_content}

命名规则：
1. 命名结构：文件核心类型（XXX与XXX案件）_年月日收 
2. 核心类型提取：必须以文件标题明确关键信息为准，仅可选"交纳诉讼费用通知书""民事判决书""民事裁定书""民事调解书"，不可以胡编乱造，一定要解析完法律文书再提取。 
3. 案件双方规范：必须从文件中提取原告、被告（个人/单位）完整名称，格式为"XXX与XXX案件"。多方参与时按"主要方+与+其他方（并列）案件"标注（如"甲与乙、丙、丁公司案件"） 
4. 年月日要求：填写接收文件的8位数字今天日期，不可省略或格式错误 
5. 禁止事项：不得直接使用原文件名（如"asdasd.pdf"）作为核心类型，不得删减命名结构任一要素，不得更改格式顺序 
6.参考示例：交纳诉讼费用通知书（王子烨与陈子健、微米数字网络科技有限公司案件）_20251114收 
7. 最后仅返回1个命名结果，不得附加任何额外说明、解释或多余内容。
"""
    }
]

# 调用API
completion = client.chat.completions.create(
    model="moonshot-v1-8k",  # 使用与Swift相同的模型
    messages=messages,
    temperature=0.1,  # 使用与Swift相同的温度
)

print(completion.choices[0].message.content)
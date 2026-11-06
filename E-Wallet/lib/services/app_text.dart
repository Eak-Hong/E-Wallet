import 'language_service.dart';

class AppText {
  static String get(String key) {
    final language = LanguageService.languageNotifier.value;

    final translations = {
      // ============================================================
      // GENERAL
      // ============================================================
      'welcome': {
        'English': 'Welcome back!',
        'Khmer': 'សូមស្វាគមន៍មកវិញ!',
        'Chinese': '欢迎回来！',
      },

      'e_wallet': {
        'English': 'E-Wallet',
        'Khmer': 'កាបូបអេឡិចត្រូនិក',
        'Chinese': '电子钱包',
      },

      'manage_money': {
        'English': 'Manage your money easily and securely.',
        'Khmer': 'គ្រប់គ្រងប្រាក់របស់អ្នកបានយ៉ាងងាយស្រួល និងមានសុវត្ថិភាព។',
        'Chinese': '轻松、安全地管理您的资金。',
      },

      // ============================================================
      // DASHBOARD
      // ============================================================
      'total_balance': {
        'English': 'Total Balance',
        'Khmer': 'សមតុល្យសរុប',
        'Chinese': '总余额',
      },

      'available_balance': {
        'English': 'Available Balance',
        'Khmer': 'សមតុល្យដែលអាចប្រើបាន',
        'Chinese': '可用余额',
      },

      'quick_actions': {
        'English': 'Quick Actions',
        'Khmer': 'សកម្មភាពរហ័ស',
        'Chinese': '快捷操作',
      },

      'add_money': {
        'English': 'Add Money',
        'Khmer': 'បញ្ចូលប្រាក់',
        'Chinese': '充值',
      },

      'send_money': {
        'English': 'Send Money',
        'Khmer': 'ផ្ញើប្រាក់',
        'Chinese': '转账',
      },

      'receive': {'English': 'Receive', 'Khmer': 'ទទួលប្រាក់', 'Chinese': '收款'},

      'transactions': {
        'English': 'Transactions',
        'Khmer': 'ប្រតិបត្តិការ',
        'Chinese': '交易记录',
      },

      'financial_overview': {
        'English': 'Financial Overview',
        'Khmer': 'ទិដ្ឋភាពទូទៅហិរញ្ញវត្ថុ',
        'Chinese': '财务概览',
      },

      'income': {'English': 'Income', 'Khmer': 'ចំណូល', 'Chinese': '收入'},

      'expenses': {'English': 'Expenses', 'Khmer': 'ចំណាយ', 'Chinese': '支出'},

      'recent_transactions': {
        'English': 'Recent Transactions',
        'Khmer': 'ប្រតិបត្តិការថ្មីៗ',
        'Chinese': '最近交易',
      },

      'view_all': {
        'English': 'View All',
        'Khmer': 'មើលទាំងអស់',
        'Chinese': '查看全部',
      },

      'no_transactions': {
        'English': 'No transactions yet',
        'Khmer': 'មិនទាន់មានប្រតិបត្តិការទេ',
        'Chinese': '暂无交易记录',
      },

      // ============================================================
      // SETTINGS
      // ============================================================
      'settings': {'English': 'Settings', 'Khmer': 'ការកំណត់', 'Chinese': '设置'},

      'preferences': {
        'English': 'Preferences',
        'Khmer': 'ចំណូលចិត្ត',
        'Chinese': '偏好设置',
      },

      'notifications': {
        'English': 'Notifications',
        'Khmer': 'ការជូនដំណឹង',
        'Chinese': '通知',
      },

      'notification_subtitle': {
        'English': 'Receive transaction notifications',
        'Khmer': 'ទទួលការជូនដំណឹងអំពីប្រតិបត្តិការ',
        'Chinese': '接收交易通知',
      },

      'dark_mode': {
        'English': 'Dark Mode',
        'Khmer': 'មុខងារងងឹត',
        'Chinese': '深色模式',
      },

      'dark_mode_subtitle': {
        'English': 'Use dark appearance',
        'Khmer': 'ប្រើរូបរាងងងឹត',
        'Chinese': '使用深色外观',
      },

      'security': {
        'English': 'Security',
        'Khmer': 'សុវត្ថិភាព',
        'Chinese': '安全',
      },

      'other': {'English': 'Other', 'Khmer': 'ផ្សេងៗ', 'Chinese': '其他'},

      // ============================================================
      // LANGUAGE
      // ============================================================
      'language': {'English': 'Language', 'Khmer': 'ភាសា', 'Chinese': '语言'},

      'choose_language': {
        'English': 'Choose Language',
        'Khmer': 'ជ្រើសរើសភាសា',
        'Chinese': '选择语言',
      },

      'selected_language': {
        'English': 'Selected language',
        'Khmer': 'ភាសាដែលបានជ្រើសរើស',
        'Chinese': '已选择的语言',
      },

      'change_language': {
        'English': 'Change Language',
        'Khmer': 'ប្តូរភាសា',
        'Chinese': '更改语言',
      },

      // ============================================================
      // LOGIN / REGISTER
      // ============================================================
      'email': {'English': 'Email', 'Khmer': 'អ៊ីមែល', 'Chinese': '邮箱'},

      'password': {
        'English': 'Password',
        'Khmer': 'ពាក្យសម្ងាត់',
        'Chinese': '密码',
      },

      'confirm_password': {
        'English': 'Confirm Password',
        'Khmer': 'បញ្ជាក់ពាក្យសម្ងាត់',
        'Chinese': '确认密码',
      },

      'full_name': {
        'English': 'Full Name',
        'Khmer': 'ឈ្មោះពេញ',
        'Chinese': '姓名',
      },

      'phone_number': {
        'English': 'Phone Number',
        'Khmer': 'លេខទូរស័ព្ទ',
        'Chinese': '电话号码',
      },

      'enter_email': {
        'English': 'Enter your email',
        'Khmer': 'បញ្ចូលអ៊ីមែលរបស់អ្នក',
        'Chinese': '请输入您的邮箱',
      },

      'enter_password': {
        'English': 'Enter your password',
        'Khmer': 'បញ្ចូលពាក្យសម្ងាត់របស់អ្នក',
        'Chinese': '请输入您的密码',
      },

      'enter_phone': {
        'English': 'Enter your phone number',
        'Khmer': 'បញ្ចូលលេខទូរស័ព្ទរបស់អ្នក',
        'Chinese': '请输入您的电话号码',
      },

      'login': {'English': 'LOGIN', 'Khmer': 'ចូលគណនី', 'Chinese': '登录'},

      'create_account': {
        'English': 'Create Account',
        'Khmer': 'បង្កើតគណនី',
        'Chinese': '创建账户',
      },

      'create_your_account': {
        'English': 'Create Your Account',
        'Khmer': 'បង្កើតគណនីរបស់អ្នក',
        'Chinese': '创建您的账户',
      },

      'register': {'English': 'REGISTER', 'Khmer': 'ចុះឈ្មោះ', 'Chinese': '注册'},

      'welcome_back': {
        'English': 'Welcome Back',
        'Khmer': 'សូមស្វាគមន៍មកវិញ',
        'Chinese': '欢迎回来',
      },

      // ============================================================
      // LOGIN / REGISTER MESSAGES
      // ============================================================
      'please_fill_all_fields': {
        'English': 'Please fill in all fields',
        'Khmer': 'សូមបំពេញព័ត៌មានទាំងអស់',
        'Chinese': '请填写所有字段',
      },

      'please_enter_email_password': {
        'English': 'Please enter email and password',
        'Khmer': 'សូមបញ្ចូលអ៊ីមែល និងពាក្យសម្ងាត់',
        'Chinese': '请输入邮箱和密码',
      },

      'invalid_email_password': {
        'English': 'Invalid email or password',
        'Khmer': 'អ៊ីមែល ឬពាក្យសម្ងាត់មិនត្រឹមត្រូវ',
        'Chinese': '邮箱或密码错误',
      },

      'passwords_do_not_match': {
        'English': 'Passwords do not match',
        'Khmer': 'ពាក្យសម្ងាត់មិនត្រូវគ្នា',
        'Chinese': '两次输入的密码不一致',
      },

      'email_already_exists': {
        'English': 'Email already exists',
        'Khmer': 'អ៊ីមែលនេះមានរួចហើយ',
        'Chinese': '该邮箱已存在',
      },

      'registration_successful': {
        'English': 'Registration successful!',
        'Khmer': 'ការចុះឈ្មោះបានជោគជ័យ!',
        'Chinese': '注册成功！',
      },

      'already_have_account': {
        'English': 'Already have an account? Login',
        'Khmer': 'មានគណនីរួចហើយ? ចូលគណនី',
        'Chinese': '已经有账户？登录',
      },

      // ============================================================
      // CHANGE PASSWORD
      // ============================================================
      'change_password': {
        'English': 'Change Password',
        'Khmer': 'ប្តូរពាក្យសម្ងាត់',
        'Chinese': '修改密码',
      },

      'current_password': {
        'English': 'Current Password',
        'Khmer': 'ពាក្យសម្ងាត់បច្ចុប្បន្ន',
        'Chinese': '当前密码',
      },

      'new_password': {
        'English': 'New Password',
        'Khmer': 'ពាក្យសម្ងាត់ថ្មី',
        'Chinese': '新密码',
      },

      'confirm_new_password': {
        'English': 'Confirm New Password',
        'Khmer': 'បញ្ជាក់ពាក្យសម្ងាត់ថ្មី',
        'Chinese': '确认新密码',
      },

      'current_password_incorrect': {
        'English': 'Current password is incorrect',
        'Khmer': 'ពាក្យសម្ងាត់បច្ចុប្បន្នមិនត្រឹមត្រូវ',
        'Chinese': '当前密码错误',
      },

      'password_min_6': {
        'English': 'New password must be at least 6 characters',
        'Khmer': 'ពាក្យសម្ងាត់ថ្មីត្រូវមានយ៉ាងតិច 6 តួអក្សរ',
        'Chinese': '新密码至少需要 6 个字符',
      },

      'password_not_match': {
        'English': 'New passwords do not match',
        'Khmer': 'ពាក្យសម្ងាត់ថ្មីមិនត្រូវគ្នា',
        'Chinese': '两次输入的新密码不一致',
      },

      'password_must_be_different': {
        'English': 'New password must be different from current password',
        'Khmer': 'ពាក្យសម្ងាត់ថ្មីត្រូវខុសពីពាក្យសម្ងាត់បច្ចុប្បន្ន',
        'Chinese': '新密码必须与当前密码不同',
      },

      'password_changed_successfully': {
        'English': 'Password changed successfully',
        'Khmer': 'បានប្តូរពាក្យសម្ងាត់ដោយជោគជ័យ',
        'Chinese': '密码修改成功',
      },

      // ============================================================
      // SIGN OUT
      // ============================================================
      'sign_out': {'English': 'Sign Out', 'Khmer': 'ចាកចេញ', 'Chinese': '退出登录'},

      'confirm_sign_out': {
        'English': 'Are you sure you want to sign out?',
        'Khmer': 'តើអ្នកប្រាកដថាចង់ចាកចេញមែនទេ?',
        'Chinese': '确定要退出登录吗？',
      },

      'cancel': {'English': 'Cancel', 'Khmer': 'បោះបង់', 'Chinese': '取消'},

      'save': {'English': 'Save', 'Khmer': 'រក្សាទុក', 'Chinese': '保存'},

      // ============================================================
      // PROFILE
      // ============================================================
      'profile': {
        'English': 'Profile',
        'Khmer': 'ប្រវត្តិរូប',
        'Chinese': '个人资料',
      },

      // ============================================================
      // QR
      // ============================================================
      'my_qr': {
        'English': 'My QR',
        'Khmer': 'QR របស់ខ្ញុំ',
        'Chinese': '我的二维码',
      },

      'scan_qr': {
        'English': 'Scan QR',
        'Khmer': 'ស្កេន QR',
        'Chinese': '扫描二维码',
      },

      'invalid_ewallet_qr': {
        'English': 'Invalid E-Wallet QR code',
        'Khmer': 'QR E-Wallet មិនត្រឹមត្រូវ',
        'Chinese': '无效的电子钱包二维码',
      },

      'client_not_registered': {
        'English': 'Client is not registered',
        'Khmer': 'អតិថិជនមិនទាន់បានចុះឈ្មោះ',
        'Chinese': '客户尚未注册',
      },

      'cannot_send_self': {
        'English': 'You cannot send money to yourself',
        'Khmer': 'អ្នកមិនអាចផ្ញើប្រាក់ទៅខ្លួនឯងបានទេ',
        'Chinese': '您不能给自己转账',
      },

      'invalid_qr': {
        'English': 'Invalid QR code',
        'Khmer': 'QR មិនត្រឹមត្រូវ',
        'Chinese': '无效的二维码',
      },

      // ============================================================
      // ABOUT
      // ============================================================
      'about': {'English': 'About', 'Khmer': 'អំពី', 'Chinese': '关于'},

      'security_settings': {
        'English': 'Security Settings',
        'Khmer': 'ការកំណត់សុវត្ថិភាព',
        'Chinese': '安全设置',
      },

      'security_status': {
        'English': 'Security Status',
        'Khmer': 'ស្ថានភាពសុវត្ថិភាព',
        'Chinese': '安全状态',
      },

      'account_protected': {
        'English': 'Your account is protected',
        'Khmer': 'គណនីរបស់អ្នកត្រូវបានការពារ',
        'Chinese': '您的账户受到保护',
      },

      'password_protection': {
        'English': 'Password Protection',
        'Khmer': 'ការការពារដោយពាក្យសម្ងាត់',
        'Chinese': '密码保护',
      },

      'password_required': {
        'English': 'Password is required to access your account',
        'Khmer': 'ត្រូវការពាក្យសម្ងាត់ដើម្បីចូលប្រើគណនីរបស់អ្នក',
        'Chinese': '访问您的账户需要密码',
      },

      'transfer_verification': {
        'English': 'Transfer Verification',
        'Khmer': 'ការផ្ទៀងផ្ទាត់ការផ្ទេរ',
        'Chinese': '转账验证',
      },

      'transfer_verification_subtitle': {
        'English': 'Require password before sending money',
        'Khmer': 'តម្រូវឱ្យបញ្ចូលពាក្យសម្ងាត់មុនពេលផ្ញើប្រាក់',
        'Chinese': '转账前需要输入密码',
      },

      'transfer_verification_enabled': {
        'English': 'Transfer verification enabled',
        'Khmer': 'បានបើកការផ្ទៀងផ្ទាត់ការផ្ទេរ',
        'Chinese': '已启用转账验证',
      },

      'transfer_verification_disabled': {
        'English': 'Transfer verification disabled',
        'Khmer': 'បានបិទការផ្ទៀងផ្ទាត់ការផ្ទេរ',
        'Chinese': '已关闭转账验证',
      },

      'wallet_id': {
        'English': 'Wallet ID',
        'Khmer': 'លេខសម្គាល់កាបូប',
        'Chinese': '钱包 ID',
      },

      'enabled': {'English': 'Enabled', 'Khmer': 'បានបើក', 'Chinese': '已启用'},

      'disabled': {'English': 'Disabled', 'Khmer': 'បានបិទ', 'Chinese': '已关闭'},

      'security_warning': {
        'English': 'For your security, never share your password with anyone.',
        'Khmer':
            'ដើម្បីសុវត្ថិភាពរបស់អ្នក សូមកុំចែករំលែកពាក្យសម្ងាត់របស់អ្នកជាមួយអ្នកដទៃ។',
        'Chinese': '为了您的安全，请勿与任何人分享您的密码。',
      },

      'require_password_transfer': {
        'English': 'Require password before sending money',
        'Khmer': 'តម្រូវឱ្យបញ្ចូលពាក្យសម្ងាត់មុនពេលផ្ញើប្រាក់',
        'Chinese': '转账前需要输入密码',
      },

      'security_info': {
        'English': 'For your security, never share your password with anyone.',
        'Khmer':
            'ដើម្បីសុវត្ថិភាពរបស់អ្នក សូមកុំចែករំលែកពាក្យសម្ងាត់របស់អ្នកជាមួយនរណាម្នាក់។',
        'Chinese': '为了您的安全，请勿与任何人分享您的密码。',
      },

      // ============================================================
      // ABOUT
      // ============================================================
      'application': {
        'English': 'Application',
        'Khmer': 'កម្មវិធី',
        'Chinese': '应用程序',
      },

      'version': {'English': 'Version', 'Khmer': 'កំណែ', 'Chinese': '版本'},

      'platform': {'English': 'Platform', 'Khmer': 'វេទិកា', 'Chinese': '平台'},

      'features': {'English': 'Features', 'Khmer': 'មុខងារ', 'Chinese': '功能'},

      'wallet_management': {
        'English': 'Wallet Management',
        'Khmer': 'ការគ្រប់គ្រងកាបូប',
        'Chinese': '钱包管理',
      },

      'receive_money': {
        'English': 'Receive Money',
        'Khmer': 'ទទួលប្រាក់',
        'Chinese': '接收资金',
      },

      'qr_code_payments': {
        'English': 'QR Code Payments',
        'Khmer': 'ការទូទាត់តាម QR Code',
        'Chinese': '二维码支付',
      },

      'transaction_history': {
        'English': 'Transaction History',
        'Khmer': 'ប្រវត្តិប្រតិបត្តិការ',
        'Chinese': '交易记录',
      },

      'transaction_notifications': {
        'English': 'Transaction Notifications',
        'Khmer': 'ការជូនដំណឹងអំពីប្រតិបត្តិការ',
        'Chinese': '交易通知',
      },

      'security_features': {
        'English': 'Security Features',
        'Khmer': 'មុខងារសុវត្ថិភាព',
        'Chinese': '安全功能',
      },

      'ewallet_management_system': {
        'English': 'E-Wallet Management System',
        'Khmer': 'ប្រព័ន្ធគ្រប់គ្រងកាបូបអេឡិចត្រូនិក',
        'Chinese': '电子钱包管理系统',
      },

      'about_description': {
        'English':
            'E-Wallet is an electronic wallet management system '
            'that allows users to manage their balance, send and '
            'receive money, make QR code payments, and view '
            'transaction history easily.',

        'Khmer':
            'E-Wallet គឺជាប្រព័ន្ធគ្រប់គ្រងកាបូបអេឡិចត្រូនិក '
            'ដែលអនុញ្ញាតឱ្យអ្នកប្រើប្រាស់គ្រប់គ្រងសមតុល្យ '
            'ផ្ញើប្រាក់ ទទួលប្រាក់ ប្រើ QR Code '
            'និងពិនិត្យប្រវត្តិប្រតិបត្តិការបានយ៉ាងងាយស្រួល។',

        'Chinese':
            'E-Wallet 是一个电子钱包管理系统，'
            '用户可以管理余额、发送和接收资金、'
            '使用二维码支付以及查看交易记录。',
      },

      'edit_profile': {
        'English': 'Edit Profile',
        'Khmer': 'កែប្រែប្រវត្តិរូប',
        'Chinese': '编辑个人资料',
      },

      'save_changes': {
        'English': 'Save Changes',
        'Khmer': 'រក្សាទុកការផ្លាស់ប្តូរ',
        'Chinese': '保存更改',
      },

      'invalid_email': {
        'English': 'Please enter a valid email',
        'Khmer': 'សូមបញ្ចូលអ៊ីមែលដែលត្រឹមត្រូវ',
        'Chinese': '请输入有效的邮箱',
      },

      'no_notifications': {
        'English': 'No notifications',
        'Khmer': 'មិនមានការជូនដំណឹងទេ',
        'Chinese': '暂无通知',
      },

      'money_received': {
        'English': 'Money Received',
        'Khmer': 'បានទទួលប្រាក់',
        'Chinese': '收到款项',
      },

      'money_sent': {
        'English': 'Money Sent',
        'Khmer': 'បានផ្ញើប្រាក់',
        'Chinese': '已发送款项',
      },

      'money_received_message': {
        'English': 'You received money from {name}',
        'Khmer': 'អ្នកបានទទួលប្រាក់ពី {name}',
        'Chinese': '您收到来自 {name} 的款项',
      },

      'money_sent_message': {
        'English': 'You sent money to {name}',
        'Khmer': 'អ្នកបានផ្ញើប្រាក់ទៅ {name}',
        'Chinese': '您已向 {name} 发送款项',
      },

      // ============================================================
      // NOTIFICATIONS
      // ============================================================
      'notifications_title': {
        'English': 'Notifications',
        'Khmer': 'ការជូនដំណឹង',
        'Chinese': '通知',
      },

      // ============================================================
      // NOTIFICATION MESSAGES
      // ============================================================
      'sent_notification_message': {
        'English': 'You sent {amount} to {name}.',
        'Khmer': 'អ្នកបានផ្ញើប្រាក់ {amount} ទៅ {name}។',
        'Chinese': '您已向 {name} 转账 {amount}。',
      },

      'received_notification_message': {
        'English': 'You received {amount} from {name}.',
        'Khmer': 'អ្នកបានទទួលប្រាក់ {amount} ពី {name}។',
        'Chinese': '您从 {name} 收到了 {amount}。',
      },

      'notification_date': {
        'English': '{date}',
        'Khmer': '{date}',
        'Chinese': '{date}',
      },

      // ============================================================
      // ADD MONEY
      // ============================================================
      'add_money_title': {
        'English': 'Add Money',
        'Khmer': 'បញ្ចូលប្រាក់',
        'Chinese': '充值',
      },

      'add_money_to_wallet': {
        'English': 'Add Money to Wallet',
        'Khmer': 'បញ្ចូលប្រាក់ទៅក្នុងកាបូប',
        'Chinese': '向钱包充值',
      },

      'choose_payment_method': {
        'English': 'Choose a payment method and enter the amount.',
        'Khmer': 'ជ្រើសរើសវិធីទូទាត់ និងបញ្ចូលចំនួនទឹកប្រាក់។',
        'Chinese': '选择付款方式并输入金额。',
      },

      'payment_method': {
        'English': 'Payment Method',
        'Khmer': 'វិធីទូទាត់',
        'Chinese': '付款方式',
      },

      'bank_account': {
        'English': 'Bank Account',
        'Khmer': 'គណនីធនាគារ',
        'Chinese': '银行账户',
      },

      'debit_card': {
        'English': 'Debit Card',
        'Khmer': 'កាតឥណពន្ធ',
        'Chinese': '借记卡',
      },

      'credit_card': {
        'English': 'Credit Card',
        'Khmer': 'កាតឥណទាន',
        'Chinese': '信用卡',
      },

      'bank_information': {
        'English': 'Bank Information',
        'Khmer': 'ព័ត៌មានធនាគារ',
        'Chinese': '银行信息',
      },

      'bank_name': {
        'English': 'Bank Name',
        'Khmer': 'ឈ្មោះធនាគារ',
        'Chinese': '银行名称',
      },

      'bank_account_number': {
        'English': 'Bank Account Number',
        'Khmer': 'លេខគណនីធនាគារ',
        'Chinese': '银行账号',
      },

      'card_information': {
        'English': 'Card Information',
        'Khmer': 'ព័ត៌មានកាត',
        'Chinese': '卡片信息',
      },

      'card_number': {
        'English': 'Card Number',
        'Khmer': 'លេខកាត',
        'Chinese': '卡号',
      },

      'card_holder_name': {
        'English': 'Card Holder Name',
        'Khmer': 'ឈ្មោះម្ចាស់កាត',
        'Chinese': '持卡人姓名',
      },

      'expiry': {
        'English': 'Expiry',
        'Khmer': 'កាលបរិច្ឆេទផុតកំណត់',
        'Chinese': '有效期',
      },

      'cvv': {'English': 'CVV', 'Khmer': 'CVV', 'Chinese': 'CVV'},

      'amount': {
        'English': 'Amount',
        'Khmer': 'ចំនួនទឹកប្រាក់',
        'Chinese': '金额',
      },

      'enter_amount': {
        'English': 'Enter amount',
        'Khmer': 'បញ្ចូលចំនួនទឹកប្រាក់',
        'Chinese': '输入金额',
      },

      'add_money_button': {
        'English': 'ADD MONEY',
        'Khmer': 'បញ្ចូលប្រាក់',
        'Chinese': '充值',
      },

      // ============================================================
      // ADD MONEY - REVIEW PAYMENT
      // ============================================================
      'review_payment': {
        'English': 'Review Payment',
        'Khmer': 'ពិនិត្យការទូទាត់',
        'Chinese': '确认付款',
      },

      'review_payment_details': {
        'English': 'Please review your payment details.',
        'Khmer': 'សូមពិនិត្យព័ត៌មានការទូទាត់របស់អ្នក។',
        'Chinese': '请检查您的付款信息。',
      },

      'confirm_payment': {
        'English': 'Confirm Payment',
        'Khmer': 'បញ្ជាក់ការទូទាត់',
        'Chinese': '确认付款',
      },

      'back': {'English': 'Back', 'Khmer': 'ត្រឡប់ក្រោយ', 'Chinese': '返回'},

      // ============================================================
      // ADD MONEY - PROCESSING / RESULT
      // ============================================================
      'processing_payment': {
        'English': 'Processing payment...',
        'Khmer': 'កំពុងដំណើរការការទូទាត់...',
        'Chinese': '正在处理付款...',
      },

      'money_added': {
        'English': 'Money Added',
        'Khmer': 'បានបញ្ចូលប្រាក់',
        'Chinese': '充值成功',
      },

      'money_added_message': {
        'English': '{amount} added to your wallet via {method}.',
        'Khmer':
            'បានបញ្ចូលប្រាក់ {amount} ទៅក្នុងកាបូបរបស់អ្នកតាមរយៈ {method}។',
        'Chinese': '已通过 {method} 向您的钱包充值 {amount}。',
      },

      // ============================================================
      // ADD MONEY - VALIDATION / ERROR MESSAGES
      // ============================================================
      'invalid_amount': {
        'English': 'Please enter a valid amount',
        'Khmer': 'សូមបញ្ចូលចំនួនទឹកប្រាក់ដែលត្រឹមត្រូវ',
        'Chinese': '请输入有效的金额',
      },

      'minimum_add_money': {
        'English': 'Minimum add money amount is \$1.00',
        'Khmer': 'ចំនួនប្រាក់អប្បបរមាសម្រាប់បញ្ចូលគឺ \$1.00',
        'Chinese': '最低充值金额为 \$1.00',
      },

      'maximum_add_money': {
        'English': 'Maximum add money amount is \$50,000.00',
        'Khmer': 'ចំនួនប្រាក់អតិបរមាសម្រាប់បញ្ចូលគឺ \$50,000.00',
        'Chinese': '最高充值金额为 \$50,000.00',
      },

      'daily_add_money_limit': {
        'English': 'Daily add money limit exceeded. Remaining limit: {amount}',
        'Khmer': 'លើសចំនួនកំណត់បញ្ចូលប្រាក់ប្រចាំថ្ងៃ។ ចំនួនដែលនៅសល់៖ {amount}',
        'Chinese': '已超过每日充值限额。剩余限额：{amount}',
      },

      'enter_bank_name': {
        'English': 'Please enter your bank name',
        'Khmer': 'សូមបញ្ចូលឈ្មោះធនាគាររបស់អ្នក',
        'Chinese': '请输入您的银行名称',
      },

      'enter_bank_account_number': {
        'English': 'Please enter your bank account number',
        'Khmer': 'សូមបញ្ចូលលេខគណនីធនាគាររបស់អ្នក',
        'Chinese': '请输入您的银行账号',
      },

      'invalid_bank_account_number': {
        'English': 'Bank account number must contain 8 to 20 digits',
        'Khmer': 'លេខគណនីធនាគារត្រូវមានពី 8 ដល់ 20 ខ្ទង់',
        'Chinese': '银行账号必须包含 8 至 20 位数字',
      },

      'enter_card_number': {
        'English': 'Please enter your card number',
        'Khmer': 'សូមបញ្ចូលលេខកាតរបស់អ្នក',
        'Chinese': '请输入您的卡号',
      },

      'invalid_card_number': {
        'English': 'Card number must contain exactly 16 digits',
        'Khmer': 'លេខកាតត្រូវមាន 16 ខ្ទង់ពិតប្រាកដ',
        'Chinese': '卡号必须包含 16 位数字',
      },

      'enter_card_holder_name': {
        'English': 'Please enter the card holder name',
        'Khmer': 'សូមបញ្ចូលឈ្មោះម្ចាស់កាត',
        'Chinese': '请输入持卡人姓名',
      },

      'enter_expiry': {
        'English': 'Please enter the card expiry date',
        'Khmer': 'សូមបញ្ចូលកាលបរិច្ឆេទផុតកំណត់របស់កាត',
        'Chinese': '请输入卡片有效期',
      },

      'invalid_expiry': {
        'English': 'Expiry must use MM/YY format',
        'Khmer': 'កាលបរិច្ឆេទផុតកំណត់ត្រូវប្រើទម្រង់ MM/YY',
        'Chinese': '有效期必须使用 MM/YY 格式',
      },

      'card_expired': {
        'English': 'This card has expired',
        'Khmer': 'កាតនេះបានផុតកំណត់',
        'Chinese': '此卡已过期',
      },

      'enter_cvv': {
        'English': 'Please enter the CVV',
        'Khmer': 'សូមបញ្ចូលលេខ CVV',
        'Chinese': '请输入 CVV',
      },

      'invalid_cvv': {
        'English': 'CVV must contain exactly 3 digits',
        'Khmer': 'លេខ CVV ត្រូវមាន 3 ខ្ទង់ពិតប្រាកដ',
        'Chinese': 'CVV 必须包含 3 位数字',
      },

      'payment_failed': {
        'English': 'Payment failed. Your wallet was not charged.',
        'Khmer': 'ការទូទាត់បានបរាជ័យ។ កាបូបរបស់អ្នកមិនត្រូវបានកាត់ប្រាក់ទេ។',
        'Chinese': '付款失败，您的钱包未被扣款。',
      },

      // ============================================================
      // SEND MONEY
      // ============================================================
      'no_recipient_selected': {
        'English': 'No recipient selected',
        'Khmer': 'មិនទាន់បានជ្រើសរើសអ្នកទទួល',
        'Chinese': '尚未选择收款人',
      },

      'scan_qr_code': {
        'English': 'Scan QR Code',
        'Khmer': 'ស្កេន QR Code',
        'Chinese': '扫描二维码',
      },

      'account_number': {
        'English': 'Account Number',
        'Khmer': 'លេខគណនី',
        'Chinese': '账号',
      },

      'enter_account_number': {
        'English': 'Enter account number',
        'Khmer': 'បញ្ចូលលេខគណនី',
        'Chinese': '输入账号',
      },

      'find_account': {
        'English': 'Find Account',
        'Khmer': 'ស្វែងរកគណនី',
        'Chinese': '查找账户',
      },

      'select_recipient_first': {
        'English': 'Please select a recipient first',
        'Khmer': 'សូមជ្រើសរើសអ្នកទទួលជាមុនសិន',
        'Chinese': '请先选择收款人',
      },

      'invalid_recipient': {
        'English': 'Invalid recipient account',
        'Khmer': 'គណនីអ្នកទទួលមិនត្រឹមត្រូវ',
        'Chinese': '收款人账户无效',
      },

      'recipient_selected': {
        'English': 'Recipient selected: {name}',
        'Khmer': 'បានជ្រើសរើសអ្នកទទួល៖ {name}',
        'Chinese': '已选择收款人：{name}',
      },

      'account_not_found': {
        'English': 'Account not found',
        'Khmer': 'រកមិនឃើញគណនី',
        'Chinese': '找不到该账户',
      },

      'unknown': {'English': 'Unknown', 'Khmer': 'មិនស្គាល់', 'Chinese': '未知'},

      'change_recipient': {
        'English': 'Change recipient',
        'Khmer': 'ប្តូរអ្នកទទួល',
        'Chinese': '更换收款人',
      },

      'minimum': {'English': 'Minimum', 'Khmer': 'អប្បបរមា', 'Chinese': '最低'},

      'maximum': {'English': 'Maximum', 'Khmer': 'អតិបរមា', 'Chinese': '最高'},

      'minimum_transfer': {
        'English': 'Minimum transfer amount is \$1.00',
        'Khmer': 'ចំនួនទឹកប្រាក់ផ្ទេរអប្បបរមាគឺ \$1.00',
        'Chinese': '最低转账金额为 \$1.00',
      },

      'maximum_transfer': {
        'English': 'Maximum transfer amount is \$50,000.00',
        'Khmer': 'ចំនួនទឹកប្រាក់ផ្ទេរអតិបរមាគឺ \$50,000.00',
        'Chinese': '最高转账金额为 \$50,000.00',
      },

      'insufficient_balance': {
        'English': 'Insufficient balance. Available: {amount}',
        'Khmer': 'សមតុល្យមិនគ្រប់គ្រាន់។ អាចប្រើបាន៖ {amount}',
        'Chinese': '余额不足。可用余额：{amount}',
      },

      'daily_send_limit': {
        'English':
            'Daily send money limit exceeded. You can send up to {amount} more today.',
        'Khmer':
            'លើសចំនួនកំណត់ផ្ទេរប្រាក់ប្រចាំថ្ងៃ។ ថ្ងៃនេះអ្នកអាចផ្ទេរបន្ថែមបាន {amount}។',
        'Chinese': '已超过每日转账限额。今天还可以转账 {amount}。',
      },

      'confirm_transfer': {
        'English': 'Confirm Transfer',
        'Khmer': 'បញ្ជាក់ការផ្ទេរ',
        'Chinese': '确认转账',
      },

      'recipient': {
        'English': 'Recipient',
        'Khmer': 'អ្នកទទួល',
        'Chinese': '收款人',
      },

      'account': {'English': 'Account', 'Khmer': 'គណនី', 'Chinese': '账户'},

      'current_balance': {
        'English': 'Current Balance',
        'Khmer': 'សមតុល្យបច្ចុប្បន្ន',
        'Chinese': '当前余额',
      },

      'remaining_balance': {
        'English': 'Remaining Balance',
        'Khmer': 'សមតុល្យនៅសល់',
        'Chinese': '剩余余额',
      },

      'confirm': {'English': 'Confirm', 'Khmer': 'បញ្ជាក់', 'Chinese': '确认'},

      'transfer_failed': {
        'English': 'Transfer failed. Please try again.',
        'Khmer': 'ការផ្ទេរប្រាក់បានបរាជ័យ។ សូមព្យាយាមម្តងទៀត។',
        'Chinese': '转账失败，请重试。',
      },

      'transfer_success': {
        'English': 'Transfer completed successfully.',
        'Khmer': 'ការផ្ទេរប្រាក់បានបញ្ចប់ដោយជោគជ័យ។',
        'Chinese': '转账成功完成。',
      },

      'money_sent_message1': {
        'English': 'You sent {amount} to {name}.',
        'Khmer': 'អ្នកបានផ្ញើប្រាក់ {amount} ទៅ {name}។',
        'Chinese': '您已向 {name} 发送 {amount}。',
      },

      // ============================================================
      // TRANSFER VERIFICATION
      // ============================================================
      'verify_transfer': {
        'English': 'Verify Transfer',
        'Khmer': 'ផ្ទៀងផ្ទាត់ការផ្ទេរ',
        'Chinese': '验证转账',
      },

      'password_required_transfer': {
        'English': 'Your password is required to complete this transfer.',
        'Khmer': 'តម្រូវឱ្យបញ្ចូលពាក្យសម្ងាត់របស់អ្នក ដើម្បីបញ្ចប់ការផ្ទេរនេះ។',
        'Chinese': '需要输入您的密码才能完成此次转账。',
      },

      'incorrect_password': {
        'English': 'Incorrect password',
        'Khmer': 'ពាក្យសម្ងាត់មិនត្រឹមត្រូវ',
        'Chinese': '密码错误',
      },

      'verify_and_send': {
        'English': 'Verify & Send',
        'Khmer': 'ផ្ទៀងផ្ទាត់ និងផ្ញើ',
        'Chinese': '验证并发送',
      },

      // ============================================================
      // MY QR CODE
      // ============================================================
      'my_qr_code': {
        'English': 'My QR Code',
        'Khmer': 'QR កូដរបស់ខ្ញុំ',
        'Chinese': '我的二维码',
      },

      'my_ewallet_qr': {
        'English': 'My E-Wallet QR',
        'Khmer': 'QR កាបូបអេឡិចត្រូនិករបស់ខ្ញុំ',
        'Chinese': '我的电子钱包二维码',
      },

      'show_qr_receive_money': {
        'English': 'Show this QR code to receive money',
        'Khmer': 'បង្ហាញ QR កូដនេះ ដើម្បីទទួលប្រាក់',
        'Chinese': '出示此二维码以接收款项',
      },

      'qr_identify_wallet': {
        'English':
            'Another user can scan this QR code to identify your wallet.',
        'Khmer':
            'អ្នកប្រើប្រាស់ផ្សេងទៀតអាចស្កេន QR កូដនេះ ដើម្បីសម្គាល់កាបូបរបស់អ្នក។',
        'Chinese': '其他用户可以扫描此二维码来识别您的钱包。',
      },

      'point_camera_wallet_qr': {
        'English': 'Point your camera at a wallet QR code',
        'Khmer': 'តម្រង់កាមេរ៉ារបស់អ្នកទៅកាន់ QR កូដកាបូប',
        'Chinese': '将摄像头对准钱包二维码',
      },

      // ============================================================
      // RECEIVE MONEY
      // ============================================================
      'receive_money_title': {
        'English': 'Receive Money',
        'Khmer': 'ទទួលប្រាក់',
        'Chinese': '收款',
      },

      'receive_money_description': {
        'English':
            'Give the information below to another client so they can send money to you.',
        'Khmer':
            'ផ្តល់ព័ត៌មានខាងក្រោមទៅអតិថិជនផ្សេងទៀត ដើម្បីឱ្យពួកគេអាចផ្ញើប្រាក់មកអ្នក។',
        'Chinese': '将以下信息提供给其他客户，以便他们向您转账。',
      },

      'name': {'English': 'Name', 'Khmer': 'ឈ្មោះ', 'Chinese': '姓名'},

      'phone': {'English': 'Phone', 'Khmer': 'ទូរស័ព្ទ', 'Chinese': '电话号码'},

      'copy_account_number': {
        'English': 'Copy Account Number',
        'Khmer': 'ចម្លងលេខគណនី',
        'Chinese': '复制账号',
      },

      'account_number_copied': {
        'English': 'Account number copied',
        'Khmer': 'បានចម្លងលេខគណនី',
        'Chinese': '账号已复制',
      },

      'not_available': {
        'English': 'Not available',
        'Khmer': 'មិនមាន',
        'Chinese': '不可用',
      },

      'how_to_receive_money': {
        'English': 'How to receive money',
        'Khmer': 'របៀបទទួលប្រាក់',
        'Chinese': '如何收款',
      },

      'receive_money_instructions': {
        'English':
            'Another client can use your account number or scan your My QR code to send money to you.',
        'Khmer':
            'អតិថិជនផ្សេងទៀតអាចប្រើលេខគណនីរបស់អ្នក ឬស្កេន QR កូដរបស់អ្នក ដើម្បីផ្ញើប្រាក់មកអ្នក។',
        'Chinese': '其他客户可以使用您的账号或扫描您的二维码向您转账。',
      },

      'done': {'English': 'Done', 'Khmer': 'រួចរាល់', 'Chinese': '完成'},

      // ============================================================
      // TRANSACTIONS
      // ============================================================
      'filter_transactions': {
        'English': 'Filter Transactions',
        'Khmer': 'តម្រងប្រតិបត្តិការ',
        'Chinese': '筛选交易',
      },

      'all': {'English': 'All', 'Khmer': 'ទាំងអស់', 'Chinese': '全部'},

      'expense': {'English': 'Expense', 'Khmer': 'ប្រាក់ចេញ', 'Chinese': '支出'},

      'no_filtered_transactions': {
        'English': 'No {type} transactions',
        'Khmer': 'មិនមានប្រតិបត្តិការ {type} ទេ',
        'Chinese': '暂无{type}交易',
      },

      'transaction_details': {
        'English': 'Transaction Details',
        'Khmer': 'ព័ត៌មានលម្អិតប្រតិបត្តិការ',
        'Chinese': '交易详情',
      },

      'description': {
        'English': 'Description',
        'Khmer': 'ការពិពណ៌នា',
        'Chinese': '描述',
      },

      'received_from': {
        'English': 'Received From',
        'Khmer': 'ទទួលពី',
        'Chinese': '收款方',
      },

      'sent_to': {'English': 'Sent To', 'Khmer': 'ផ្ញើទៅ', 'Chinese': '收款人'},

      'related_wallet_id': {
        'English': 'Related Wallet ID',
        'Khmer': 'លេខសម្គាល់កាបូបដែលពាក់ព័ន្ធ',
        'Chinese': '相关钱包 ID',
      },

      'date': {'English': 'Date', 'Khmer': 'កាលបរិច្ឆេទ', 'Chinese': '日期'},

      'status': {'English': 'Status', 'Khmer': 'ស្ថានភាព', 'Chinese': '状态'},

      'pending': {
        'English': 'Pending',
        'Khmer': 'កំពុងរង់ចាំ',
        'Chinese': '处理中',
      },

      'failed': {'English': 'Failed', 'Khmer': 'បរាជ័យ', 'Chinese': '失败'},

      'cancelled': {
        'English': 'Cancelled',
        'Khmer': 'បានបោះបង់',
        'Chinese': '已取消',
      },

      'completed': {
        'English': 'Completed',
        'Khmer': 'បានបញ្ចប់',
        'Chinese': '已完成',
      },

      'sent_to_person': {
        'English': 'Sent to {name}',
        'Khmer': 'ផ្ញើទៅ {name}',
        'Chinese': '转账给 {name}',
      },

      'received_from_person': {
        'English': 'Received from {name}',
        'Khmer': 'ទទួលពី {name}',
        'Chinese': '收到 {name} 的转账',
      },

      'added_money_via': {
        'English': 'Added Money via {method}',
        'Khmer': 'បានបញ្ចូលប្រាក់តាមរយៈ {method}',
        'Chinese': '通过{method}充值',
      },

      // ============================================================
      // NOTIFICATIONS
      // ============================================================
      'mark_all_as_read': {
        'English': 'Mark all as read',
        'Khmer': 'សម្គាល់ទាំងអស់ថាបានអាន',
        'Chinese': '全部标记为已读',
      },

      // ============================================================
      // PROFILE
      // ============================================================
      'save_profile': {
        'English': 'Save Profile',
        'Khmer': 'រក្សាទុកប្រវត្តិរូប',
        'Chinese': '保存个人资料',
      },

      'save_profile_confirmation': {
        'English': 'Are you sure you want to save these profile changes?',
        'Khmer': 'តើអ្នកប្រាកដថាចង់រក្សាទុកការផ្លាស់ប្តូរប្រវត្តិរូបនេះឬទេ?',
        'Chinese': '确定要保存这些个人资料更改吗？',
      },

      'profile_updated': {
        'English': 'Profile updated successfully',
        'Khmer': 'បានធ្វើបច្ចុប្បន្នភាពប្រវត្តិរូបដោយជោគជ័យ',
        'Chinese': '个人资料更新成功',
      },

      'choose_from_gallery': {
        'English': 'Choose from Gallery',
        'Khmer': 'ជ្រើសរើសពីវិចិត្រសាល',
        'Chinese': '从相册选择',
      },

      'take_photo': {
        'English': 'Take Photo',
        'Khmer': 'ថតរូប',
        'Chinese': '拍照',
      },

      'remove_photo': {
        'English': 'Remove Photo',
        'Khmer': 'លុបរូបថត',
        'Chinese': '删除照片',
      },

      'hide_balance': {
        'English': 'Hide balance',
        'Khmer': 'លាក់សមតុល្យ',
        'Chinese': '隐藏余额',
      },

      'show_balance': {
        'English': 'Show balance',
        'Khmer': 'បង្ហាញសមតុល្យ',
        'Chinese': '显示余额',
      },

      'transaction_analytics': {
        'English': 'Transaction Analytics',
        'Khmer': 'វិភាគប្រតិបត្តិការ',
        'Chinese': '交易分析',
      },

      'net_balance': {
        'English': 'Net Balance',
        'Khmer': 'សមតុល្យសុទ្ធ',
        'Chinese': '净余额',
      },

      'no_monthly_transactions': {
        'English': 'No transactions for this month',
        'Khmer': 'មិនមានប្រតិបត្តិការសម្រាប់ខែនេះ',
        'Chinese': '本月暂无交易',
      },

      'previous_month': {
        'English': 'Previous month',
        'Khmer': 'ខែមុន',
        'Chinese': '上个月',
      },

      'next_month': {
        'English': 'Next month',
        'Khmer': 'ខែក្រោយ',
        'Chinese': '下个月',
      },

      'day': {'English': 'Day', 'Khmer': 'ថ្ងៃ', 'Chinese': '日'},

      'month': {'English': 'Month', 'Khmer': 'ខែ', 'Chinese': '月'},

      'no_analytics_transactions': {
        'English': 'No transactions for this period',
        'Khmer': 'មិនមានប្រតិបត្តិការសម្រាប់រយៈពេលនេះ',
        'Chinese': '此期间暂无交易',
      },

      'previous_day': {
        'English': 'Previous day',
        'Khmer': 'ថ្ងៃមុន',
        'Chinese': '前一天',
      },

      'next_day': {
        'English': 'Next day',
        'Khmer': 'ថ្ងៃបន្ទាប់',
        'Chinese': '后一天',
      },

      'notifications_empty_message': {
        'English': 'Your latest activity will appear here.',
        'Khmer': 'សកម្មភាពថ្មីៗរបស់អ្នកនឹងបង្ហាញនៅទីនេះ។',
        'Chinese': '您的最新活动将显示在这里。',
      },

      'notification_settings_description': {
        'English': 'Receive transaction notifications',
        'Khmer': 'ទទួលការជូនដំណឹងអំពីប្រតិបត្តិការ',
        'Chinese': '接收交易通知',
      },

      'dark_mode_description': {
        'English': 'Use dark appearance',
        'Khmer': 'ប្រើរូបរាងងងឹត',
        'Chinese': '使用深色外观',
      },

      'daily_limit': {
        'English': 'Daily Limit',
        'Khmer': 'កំណត់ប្រចាំថ្ងៃ',
        'Chinese': '每日限额',
      },

      'remaining': {'English': 'remaining', 'Khmer': 'នៅសល់', 'Chinese': '剩余'},

      'account_information': {
        'English': 'Account Information',
        'Khmer': 'ព័ត៌មានគណនី',
        'Chinese': '账户信息',
      },

      'wallet_id_copied': {
        'English': 'Wallet ID copied',
        'Khmer': 'បានចម្លងលេខសម្គាល់កាបូប',
        'Chinese': '钱包 ID 已复制',
      },

      'scan_qr_instruction': {
        'English': 'Place the QR code inside the frame',
        'Khmer': 'ដាក់ QR Code នៅក្នុងស៊ុម',
        'Chinese': '将二维码放入扫描框内',
      },

      'flash': {'English': 'Flash', 'Khmer': 'ភ្លើង', 'Chinese': '闪光灯'},

      'switch_camera': {
        'English': 'Switch Camera',
        'Khmer': 'ប្តូរកាមេរ៉ា',
        'Chinese': '切换摄像头',
      },

      'qr_scanned': {
        'English': 'QR Code Scanned',
        'Khmer': 'បានស្កេន QR Code',
        'Chinese': '二维码已扫描',
      },

      'processing_qr': {
        'English': 'Processing QR code...',
        'Khmer': 'កំពុងដំណើរការ QR Code...',
        'Chinese': '正在处理二维码...',
      },

      'transaction_history_empty_message': {
        'English': 'Your completed transactions will appear here.',
        'Khmer': 'ប្រតិបត្តិការដែលបានបញ្ចប់របស់អ្នកនឹងបង្ហាញនៅទីនេះ។',
        'Chinese': '您的已完成交易将显示在这里。',
      },

      'transaction_information': {
        'English': 'Transaction Information',
        'Khmer': 'ព័ត៌មានប្រតិបត្តិការ',
        'Chinese': '交易信息',
      },

      'or': {'English': 'OR', 'Khmer': 'ឬ', 'Chinese': '或'},

      'secure_ewallet': {
        'English': 'Secure E-Wallet',
        'Khmer': 'កាបូបអេឡិចត្រូនិកមានសុវត្ថិភាព',
        'Chinese': '安全电子钱包',
      },

      'register_description': {
        'English': 'Join us and start managing your money securely.',
        'Khmer':
            'ចូលរួមជាមួយយើង និងចាប់ផ្តើមគ្រប់គ្រងប្រាក់របស់អ្នកដោយសុវត្ថិភាព។',
        'Chinese': '加入我们，开始安全地管理您的资金。',
      },

      'personal_information': {
        'English': 'Personal Information',
        'Khmer': 'ព័ត៌មានផ្ទាល់ខ្លួន',
        'Chinese': '个人信息',
      },

      'security_information': {
        'English': 'Security Information',
        'Khmer': 'ព័ត៌មានសុវត្ថិភាព',
        'Chinese': '安全信息',
      },

      'password_too_short': {
        'English': 'Password should contain at least 6 characters.',
        'Khmer': 'ពាក្យសម្ងាត់គួរតែមានយ៉ាងហោចណាស់ 6 តួអក្សរ។',
        'Chinese': '密码至少应包含 6 个字符。',
      },

      'password_looks_good': {
        'English': 'Password looks good.',
        'Khmer': 'ពាក្យសម្ងាត់មើលទៅល្អ។',
        'Chinese': '密码看起来不错。',
      },

      'already_have_account_login': {
        'English': 'Already have an account? Login',
        'Khmer': 'មានគណនីរួចហើយ? ចូលគណនី',
        'Chinese': '已经有账户？登录',
      },

      'security_settings_title': {
        'English': 'Security Settings',
        'Khmer': 'ការកំណត់សុវត្ថិភាព',
        'Chinese': '安全设置',
      },

      'security_settings_description': {
        'English': 'Protect your account and manage your security preferences.',
        'Khmer': 'ការពារគណនីរបស់អ្នក និងគ្រប់គ្រងការកំណត់សុវត្ថិភាពរបស់អ្នក។',
        'Chinese': '保护您的账户并管理安全设置。',
      },

      'security_status_description': {
        'English': 'Your account is protected.',
        'Khmer': 'គណនីរបស់អ្នកត្រូវបានការពារ។',
        'Chinese': '您的账户受到保护。',
      },

      'password_protection_description': {
        'English': 'A password is required to access your account.',
        'Khmer': 'ត្រូវការពាក្យសម្ងាត់ដើម្បីចូលប្រើគណនីរបស់អ្នក។',
        'Chinese': '访问您的账户需要密码。',
      },

      'change_password_description': {
        'English': 'Update your account password.',
        'Khmer': 'ធ្វើបច្ចុប្បន្នភាពពាក្យសម្ងាត់គណនីរបស់អ្នក។',
        'Chinese': '更新您的账户密码。',
      },

      'transfer_security': {
        'English': 'Transfer Security',
        'Khmer': 'សុវត្ថិភាពការផ្ទេរប្រាក់',
        'Chinese': '转账安全',
      },

      'transfer_verification_description': {
        'English': 'Require your password before sending money.',
        'Khmer': 'តម្រូវឱ្យបញ្ចូលពាក្យសម្ងាត់មុនពេលផ្ញើប្រាក់។',
        'Chinese': '转账前需要输入密码。',
      },

      'account_security': {
        'English': 'Account Security',
        'Khmer': 'សុវត្ថិភាពគណនី',
        'Chinese': '账户安全',
      },

      'security_information_description': {
        'English': 'For your security, never share your password with anyone.',
        'Khmer':
            'ដើម្បីសុវត្ថិភាពរបស់អ្នក សូមកុំចែករំលែកពាក្យសម្ងាត់របស់អ្នកជាមួយអ្នកដទៃ។',
        'Chinese': '为了您的安全，请不要与任何人分享您的密码。',
      },

      'confirm_security_change': {
        'English': 'Confirm Security Change',
        'Khmer': 'បញ្ជាក់ការផ្លាស់ប្តូរសុវត្ថិភាព',
        'Chinese': '确认安全设置更改',
      },

      'disable_transfer_verification_message': {
        'English': 'Enter your password to turn off Transfer Verification.',
        'Khmer':
            'សូមបញ្ចូលពាក្យសម្ងាត់របស់អ្នក ដើម្បីបិទការផ្ទៀងផ្ទាត់ការផ្ទេរប្រាក់។',
        'Chinese': '请输入您的密码以关闭转账验证。',
      },

      'new_password_too_short': {
        'English': 'New password must be at least 6 characters',
        'Khmer': 'ពាក្យសម្ងាត់ថ្មីត្រូវមានយ៉ាងហោចណាស់ ៦ តួអក្សរ',
        'Chinese': '新密码至少需要 6 个字符',
      },

      'new_passwords_do_not_match': {
        'English': 'New passwords do not match',
        'Khmer': 'ពាក្យសម្ងាត់ថ្មីមិនត្រូវគ្នា',
        'Chinese': '两次输入的新密码不一致',
      },

      'new_password_same': {
        'English': 'New password must be different from current password',
        'Khmer': 'ពាក្យសម្ងាត់ថ្មីត្រូវតែខុសពីពាក្យសម្ងាត់បច្ចុប្បន្ន',
        'Chinese': '新密码必须与当前密码不同',
      },

      'password_strength': {
        'English': 'Password Strength',
        'Khmer': 'កម្រិតសុវត្ថិភាពពាក្យសម្ងាត់',
        'Chinese': '密码强度',
      },

      'password_strength_empty': {
        'English': 'Not set',
        'Khmer': 'មិនទាន់កំណត់',
        'Chinese': '未设置',
      },

      'password_strength_weak': {
        'English': 'Weak',
        'Khmer': 'ខ្សោយ',
        'Chinese': '弱',
      },

      'password_strength_fair': {
        'English': 'Fair',
        'Khmer': 'មធ្យម',
        'Chinese': '一般',
      },

      'password_strength_good': {
        'English': 'Good',
        'Khmer': 'ល្អ',
        'Chinese': '良好',
      },

      'password_strength_strong': {
        'English': 'Strong',
        'Khmer': 'ខ្លាំង',
        'Chinese': '强',
      },

      'password_requirement': {
        'English':
            'Use at least 6 characters. A mix of letters, numbers and symbols makes your password stronger.',
        'Khmer':
            'ប្រើយ៉ាងហោចណាស់ ៦ តួអក្សរ។ ការលាយបញ្ចូលអក្សរ លេខ និងនិមិត្តសញ្ញា នឹងធ្វើឱ្យពាក្យសម្ងាត់របស់អ្នកកាន់តែមានសុវត្ថិភាព។',
        'Chinese': '至少使用 6 个字符。混合使用字母、数字和符号可以提高密码安全性。',
      },

      'password_security': {
        'English': 'Password Security',
        'Khmer': 'សុវត្ថិភាពពាក្យសម្ងាត់',
        'Chinese': '密码安全',
      },

      'password_security_description': {
        'English': 'Choose a strong password and never share it with anyone.',
        'Khmer':
            'ជ្រើសរើសពាក្យសម្ងាត់ដែលមានសុវត្ថិភាព ហើយកុំចែករំលែកវាជាមួយអ្នកដទៃ។',
        'Chinese': '请选择强密码，并且不要与任何人分享。',
      },

      'password_security_reminder': {
        'English': 'Keep your password private and secure.',
        'Khmer': 'រក្សាពាក្យសម្ងាត់របស់អ្នកឱ្យមានភាពឯកជន និងសុវត្ថិភាព។',
        'Chinese': '请妥善保管您的密码。',
      },

      'show_password': {
        'English': 'Show password',
        'Khmer': 'បង្ហាញពាក្យសម្ងាត់',
        'Chinese': '显示密码',
      },

      'hide_password': {
        'English': 'Hide password',
        'Khmer': 'លាក់ពាក្យសម្ងាត់',
        'Chinese': '隐藏密码',
      },

      'application_information': {
        'English': 'Application Information',
        'Khmer': 'ព័ត៌មានកម្មវិធី',
        'Chinese': '应用信息',
      },

      'about_application': {
        'English': 'About the Application',
        'Khmer': 'អំពីកម្មវិធី',
        'Chinese': '关于应用程序',
      },

      'ewallet_about_description': {
        'English':
            'E-Wallet is an electronic wallet management system that allows users to manage their balance, send and receive money, make QR code payments, and view transaction history easily.',
        'Khmer':
            'E-Wallet គឺជាប្រព័ន្ធគ្រប់គ្រងកាបូបអេឡិចត្រូនិក ដែលអនុញ្ញាតឱ្យអ្នកប្រើប្រាស់គ្រប់គ្រងសមតុល្យ ផ្ញើ និងទទួលប្រាក់ ទូទាត់តាម QR Code និងពិនិត្យប្រវត្តិប្រតិបត្តិការបានយ៉ាងងាយស្រួល។',
        'Chinese': 'E-Wallet 是一个电子钱包管理系统，用户可以管理余额、发送和接收资金、使用二维码支付以及轻松查看交易记录。',
      },

      'built_with': {
        'English': 'Built With',
        'Khmer': 'បង្កើតដោយ',
        'Chinese': '技术',
      },

      'all_rights_reserved': {
        'English': 'All rights reserved.',
        'Khmer': 'រក្សាសិទ្ធិគ្រប់យ៉ាង។',
        'Chinese': '保留所有权利。',
      },

      'english_language': {
        'English': 'English language',
        'Khmer': 'ភាសាអង់គ្លេស',
        'Chinese': '英语',
      },

      'khmer_language': {
        'English': 'Khmer language',
        'Khmer': 'ភាសាខ្មែរ',
        'Chinese': '高棉语',
      },

      'chinese_language': {
        'English': 'Chinese language',
        'Khmer': 'ភាសាចិន',
        'Chinese': '中文',
      },

      'language_selection_description': {
        'English': 'Choose your preferred language for the application.',
        'Khmer': 'ជ្រើសរើសភាសាដែលអ្នកពេញចិត្តសម្រាប់កម្មវិធី។',
        'Chinese': '选择您喜欢的应用程序语言。',
      },

      'language_changed': {
        'English': 'Language changed successfully.',
        'Khmer': 'បានប្តូរភាសាដោយជោគជ័យ។',
        'Chinese': '语言切换成功。',
      },

      // ============================================================
      // PROFILE / EMAIL VERIFICATION
      // ============================================================
      'profile_photo': {
        'English': 'Profile Photo',
        'Khmer': 'រូបថតប្រវត្តិរូប',
        'Chinese': '个人头像',
      },

      'gallery': {'English': 'Gallery', 'Khmer': 'វិចិត្រសាល', 'Chinese': '相册'},

      'camera': {'English': 'Camera', 'Khmer': 'កាមេរ៉ា', 'Chinese': '相机'},

      'no_email': {
        'English': 'No email',
        'Khmer': 'មិនមានអ៊ីមែល',
        'Chinese': '没有邮箱',
      },

      'no_phone': {
        'English': 'No phone number',
        'Khmer': 'មិនមានលេខទូរស័ព្ទ',
        'Chinese': '没有电话号码',
      },

      'enter_full_name': {
        'English': 'Enter your full name',
        'Khmer': 'បញ្ចូលឈ្មោះពេញរបស់អ្នក',
        'Chinese': '请输入您的姓名',
      },

      'verification_email_sent': {
        'English': 'Verification email sent',
        'Khmer': 'បានផ្ញើអ៊ីមែលផ្ទៀងផ្ទាត់',
        'Chinese': '验证邮件已发送',
      },

      'verification_sent_to': {
        'English': 'A verification email was sent to {email}.',
        'Khmer': 'អ៊ីមែលផ្ទៀងផ្ទាត់ត្រូវបានផ្ញើទៅ {email}។',
        'Chinese': '验证邮件已发送至 {email}。',
      },

      'verify_email_before_login': {
        'English': 'Please verify your new email before logging in with it.',
        'Khmer': 'សូមផ្ទៀងផ្ទាត់អ៊ីមែលថ្មីរបស់អ្នក មុនពេលចូលដោយប្រើអ៊ីមែលនេះ។',
        'Chinese': '请先验证您的新邮箱，然后再使用该邮箱登录。',
      },

      'ok': {'English': 'OK', 'Khmer': 'យល់ព្រម', 'Chinese': '确定'},

      'email_already_in_use': {
        'English':
            'This email is already in use by another account. Please use a different email address.',
        'Khmer':
            'អ៊ីមែលនេះកំពុងត្រូវបានប្រើដោយគណនីផ្សេងទៀត។ សូមប្រើអ៊ីមែលផ្សេង។',
        'Chinese': '此电子邮件已被其他账户使用，请使用其他电子邮件地址。',
      },

      'login_again_before_change_email': {
        'English': 'Please log in again before changing your email.',
        'Khmer': 'សូមចូលគណនីម្តងទៀត មុនពេលប្តូរអ៊ីមែល។',
        'Chinese': '请重新登录后再更改邮箱。',
      },

      'email_verification_notice': {
        'English':
            'Please verify your new email address. Your email will be changed after verification.',
        'Khmer':
            'សូមផ្ទៀងផ្ទាត់អ៊ីមែលថ្មីរបស់អ្នក។ អ៊ីមែលរបស់អ្នកនឹងត្រូវបានប្តូរបន្ទាប់ពីការផ្ទៀងផ្ទាត់។',
        'Chinese': '请验证您的新邮箱地址。验证完成后，您的邮箱将被更改。',
      },

      'unable_to_select_photo': {
        'English': 'Unable to select photo',
        'Khmer': 'មិនអាចជ្រើសរើសរូបថតបានទេ',
        'Chinese': '无法选择照片',
      },

      // ============================================================
      // WITHDRAW MONEY
      // ============================================================
      'withdraw_money_title': {
        'English': 'Withdraw Money',
        'Khmer': 'ដកប្រាក់',
        'Chinese': '提现',
      },

      'withdraw_money_from_wallet': {
        'English': 'Withdraw money from your wallet',
        'Khmer': 'ដកប្រាក់ពីកាបូបរបស់អ្នក',
        'Chinese': '从您的钱包提现',
      },

      'withdraw_money_description': {
        'English': 'Transfer money from your wallet to your bank account.',
        'Khmer': 'ផ្ទេរប្រាក់ពីកាបូបរបស់អ្នកទៅគណនីធនាគារ។',
        'Chinese': '将钱包中的资金转入您的银行账户。',
      },

      'minimum_withdraw_money': {
        'English': 'Minimum withdrawal is \$1.00',
        'Khmer': 'ចំនួនដកប្រាក់អប្បបរមាគឺ \$1.00',
        'Chinese': '最低提现金额为 \$1.00',
      },

      'maximum_withdraw_money': {
        'English': 'Maximum withdrawal is \$50,000.00',
        'Khmer': 'ចំនួនដកប្រាក់អតិបរមាគឺ \$50,000.00',
        'Chinese': '最高提现金额为 \$50,000.00',
      },

      'daily_withdraw_money_limit': {
        'English': 'Daily withdrawal limit is \$50,000.00.',
        'Khmer': 'កំណត់ដកប្រាក់ប្រចាំថ្ងៃគឺ \$50,000.00។',
        'Chinese': '每日提现限额为 \$50,000.00。',
      },

      'withdraw_money_button': {
        'English': 'Withdraw Money',
        'Khmer': 'ដកប្រាក់',
        'Chinese': '提现',
      },

      'review_withdrawal': {
        'English': 'Review Withdrawal',
        'Khmer': 'ពិនិត្យការដកប្រាក់',
        'Chinese': '确认提现',
      },

      'review_withdrawal_details': {
        'English': 'Please review your withdrawal details before confirming.',
        'Khmer': 'សូមពិនិត្យព័ត៌មានការដកប្រាក់របស់អ្នក មុនពេលបញ្ជាក់។',
        'Chinese': '请在确认前检查您的提现信息。',
      },

      'confirm_withdrawal': {
        'English': 'Confirm Withdrawal',
        'Khmer': 'បញ្ជាក់ការដកប្រាក់',
        'Chinese': '确认提现',
      },

      'processing_withdrawal': {
        'English': 'Processing withdrawal...',
        'Khmer': 'កំពុងដំណើរការដកប្រាក់...',
        'Chinese': '正在处理提现...',
      },

      'withdrawal_failed': {
        'English': 'Withdrawal failed.',
        'Khmer': 'ការដកប្រាក់បានបរាជ័យ។',
        'Chinese': '提现失败。',
      },

      'withdrawal_successful': {
        'English': 'Withdrawal Successful',
        'Khmer': 'ដកប្រាក់បានជោគជ័យ',
        'Chinese': '提现成功',
      },

      'withdrawal_successful_message': {
        'English': 'You withdrew  {amount} successfully.',
        'Khmer': 'អ្នកបានដកប្រាក់  {amount} ដោយជោគជ័យ។',
        'Chinese': '您已成功提现  {amount}。',
      },

      'withdrawn_money_to': {
        'English': 'Withdraw Money to {bank}',
        'Khmer': 'បានដកប្រាក់ទៅ {bank}',
        'Chinese': '已提现至 {bank}',
      },

      'search_transactions': {
        'English': 'Search transactions...',
        'Khmer': 'ស្វែងរកប្រតិបត្តិការ...',
        'Chinese': '搜索交易...',
      },

      'money_withdrawn': {
        'English': 'Money Withdrawn',
        'Khmer': 'បានដកប្រាក់',
        'Chinese': '资金已提现',
      },

      'money_withdrawn_message': {
        'English': 'You withdrew {amount} from your wallet to {name}.',
        'Khmer': 'អ្នកបានដកប្រាក់ {amount} ពីកាបូបទៅ {name}។',
        'Chinese': '您已从钱包提现 {amount} 至 {name}。',
      },

      'settings_update_failed': {
        'English': 'Unable to update security settings.',
        'Khmer': 'មិនអាចធ្វើបច្ចុប្បន្នភាពការកំណត់សុវត្ថិភាពបានទេ។',
        'Chinese': '无法更新安全设置。',
      },

      'two_factor_authentication': {
        'English': 'Two-Factor Authentication',
        'Khmer': 'ការផ្ទៀងផ្ទាត់ពីរដំណាក់កាល',
        'Chinese': '双重身份验证',
      },

      'two_factor_authentication_description': {
        'English': 'Receive a verification code by email when signing in.',
        'Khmer': 'ទទួលលេខកូដផ្ទៀងផ្ទាត់តាមអ៊ីមែល នៅពេលចូលគណនី។',
        'Chinese': '登录时通过电子邮件接收验证码。',
      },

      'disable_two_factor_authentication': {
        'English': 'Disable Two-Factor Authentication',
        'Khmer': 'បិទការផ្ទៀងផ្ទាត់ពីរដំណាក់កាល',
        'Chinese': '关闭双重身份验证',
      },

      'disable_two_factor_message': {
        'English':
            'For your security, enter your current password to disable two-factor authentication.',
        'Khmer':
            'ដើម្បីសុវត្ថិភាពរបស់អ្នក សូមបញ្ចូលពាក្យសម្ងាត់បច្ចុប្បន្ន ដើម្បីបិទការផ្ទៀងផ្ទាត់ពីរដំណាក់កាល។',
        'Chinese': '为了您的安全，请输入当前密码以关闭双重身份验证。',
      },

      'user_not_signed_in': {
        'English': 'User is not signed in.',
        'Khmer': 'អ្នកប្រើប្រាស់មិនបានចូលគណនីទេ។',
        'Chinese': '用户尚未登录。',
      },

      'account_email_not_found': {
        'English': 'Account email not found.',
        'Khmer': 'រកមិនឃើញអ៊ីមែលគណនីទេ។',
        'Chinese': '未找到账户邮箱。',
      },

      'password_verification_failed': {
        'English': 'Password verification failed.',
        'Khmer': 'ការផ្ទៀងផ្ទាត់ពាក្យសម្ងាត់បានបរាជ័យ។',
        'Chinese': '密码验证失败。',
      },

      'two_factor_enabled_message': {
        'English': 'Two-factor authentication enabled.',
        'Khmer': 'បានបើកការផ្ទៀងផ្ទាត់ពីរដំណាក់កាល។',
        'Chinese': '双重身份验证已启用。',
      },

      'two_factor_disabled_message': {
        'English': 'Two-factor authentication disabled.',
        'Khmer': 'បានបិទការផ្ទៀងផ្ទាត់ពីរដំណាក់កាល។',
        'Chinese': '双重身份验证已关闭。',
      },

      'too_many_attempts': {
        'English': 'Too many attempts. Please try again later.',
        'Khmer': 'មានការព្យាយាមច្រើនពេក។ សូមព្យាយាមម្តងទៀតនៅពេលក្រោយ។',
        'Chinese': '尝试次数过多，请稍后再试。',
      },

      'email_verification': {
        'English': 'Email Verification',
        'Khmer': 'ការផ្ទៀងផ្ទាត់អ៊ីមែល',
        'Chinese': '电子邮件验证',
      },

      'verify_your_email': {
        'English': 'Verify Your Email',
        'Khmer': 'ផ្ទៀងផ្ទាត់អ៊ីមែលរបស់អ្នក',
        'Chinese': '验证您的电子邮件',
      },

      'enter_six_digit_code_to_continue': {
        'English': 'Enter the 6-digit verification code to continue.',
        'Khmer': 'បញ្ចូលលេខកូដផ្ទៀងផ្ទាត់ ៦ ខ្ទង់ ដើម្បីបន្ត។',
        'Chinese': '输入 6 位验证码以继续。',
      },

      'verify_code': {
        'English': 'Verify Code',
        'Khmer': 'ផ្ទៀងផ្ទាត់កូដ',
        'Chinese': '验证代码',
      },

      'resend_code': {
        'English': 'Resend Code',
        'Khmer': 'ផ្ញើកូដម្តងទៀត',
        'Chinese': '重新发送验证码',
      },

      'sending': {
        'English': 'Sending...',
        'Khmer': 'កំពុងផ្ញើ...',
        'Chinese': '正在发送...',
      },

      'please_enter_verification_code': {
        'English': 'Please enter the verification code.',
        'Khmer': 'សូមបញ្ចូលលេខកូដផ្ទៀងផ្ទាត់។',
        'Chinese': '请输入验证码。',
      },

      'verification_code_six_digits': {
        'English': 'Verification code must be 6 digits.',
        'Khmer': 'លេខកូដផ្ទៀងផ្ទាត់ត្រូវមាន ៦ ខ្ទង់។',
        'Chinese': '验证码必须为 6 位数字。',
      },

      'invalid_or_expired_verification_code': {
        'English': 'Invalid or expired verification code.',
        'Khmer': 'លេខកូដផ្ទៀងផ្ទាត់មិនត្រឹមត្រូវ ឬផុតកំណត់។',
        'Chinese': '验证码无效或已过期。',
      },

      'email_verification_successful': {
        'English': 'Email verification successful.',
        'Khmer': 'ការផ្ទៀងផ្ទាត់អ៊ីមែលបានជោគជ័យ។',
        'Chinese': '电子邮件验证成功。',
      },

      'verification_failed_try_again': {
        'English': 'Verification failed. Please try again.',
        'Khmer': 'ការផ្ទៀងផ្ទាត់បានបរាជ័យ។ សូមព្យាយាមម្តងទៀត។',
        'Chinese': '验证失败，请重试。',
      },

      'unable_to_resend_verification_code': {
        'English': 'Unable to resend verification code.',
        'Khmer': 'មិនអាចផ្ញើលេខកូដផ្ទៀងផ្ទាត់ម្តងទៀតបានទេ។',
        'Chinese': '无法重新发送验证码。',
      },

      'new_verification_code_generated': {
        'English': 'A new verification code has been generated.',
        'Khmer': 'លេខកូដផ្ទៀងផ្ទាត់ថ្មីត្រូវបានបង្កើត។',
        'Chinese': '新的验证码已生成。',
      },

      'failed_to_resend_code': {
        'English': 'Failed to resend code. Please try again.',
        'Khmer': 'មិនអាចផ្ញើកូដម្តងទៀតបានទេ។ សូមព្យាយាមម្តងទៀត។',
        'Chinese': '重新发送验证码失败，请重试。',
      },

      'forgot_password': {
        'English': 'Forgot Password',
        'Khmer': 'ភ្លេចពាក្យសម្ងាត់',
        'Chinese': '忘记密码',
      },

      'reset_your_password': {
        'English': 'Reset Your Password',
        'Khmer': 'កំណត់ពាក្យសម្ងាត់របស់អ្នកឡើងវិញ',
        'Chinese': '重置您的密码',
      },

      'forgot_password_description': {
        'English':
            'Enter your email address and we will send you a link to reset your password.',
        'Khmer':
            'បញ្ចូលអាសយដ្ឋានអ៊ីមែលរបស់អ្នក ហើយយើងនឹងផ្ញើតំណសម្រាប់កំណត់ពាក្យសម្ងាត់ឡើងវិញ។',
        'Chinese': '输入您的电子邮件地址，我们将向您发送重置密码的链接。',
      },

      'send_reset_link': {
        'English': 'Send Reset Link',
        'Khmer': 'ផ្ញើតំណកំណត់ឡើងវិញ',
        'Chinese': '发送重置链接',
      },

      'back_to_login': {
        'English': 'Back to Login',
        'Khmer': 'ត្រឡប់ទៅចូលគណនី',
        'Chinese': '返回登录',
      },

      'please_enter_email': {
        'English': 'Please enter your email address.',
        'Khmer': 'សូមបញ្ចូលអាសយដ្ឋានអ៊ីមែលរបស់អ្នក។',
        'Chinese': '请输入您的电子邮件地址。',
      },

      'password_reset_email_sent': {
        'English': 'Password reset email sent. Please check your inbox.',
        'Khmer': 'បានផ្ញើអ៊ីមែលកំណត់ពាក្យសម្ងាត់ឡើងវិញ។ សូមពិនិត្យប្រអប់សារ។',
        'Chinese': '密码重置邮件已发送，请检查您的收件箱。',
      },

      'invalid_email_address': {
        'English': 'Invalid email address.',
        'Khmer': 'អាសយដ្ឋានអ៊ីមែលមិនត្រឹមត្រូវ។',
        'Chinese': '电子邮件地址无效。',
      },

      'email_not_registered': {
        'English': 'This email is not registered.',
        'Khmer': 'អ៊ីមែលនេះមិនទាន់បានចុះឈ្មោះទេ។',
        'Chinese': '此电子邮件尚未注册。',
      },

      'password_reset_failed': {
        'English': 'Password reset failed. Please try again.',
        'Khmer': 'ការកំណត់ពាក្យសម្ងាត់ឡើងវិញបានបរាជ័យ។ សូមព្យាយាមម្តងទៀត។',
        'Chinese': '密码重置失败，请重试。',
      },

      'verify_current_password': {
        'English': 'Verify Current Password',
        'Khmer': 'ផ្ទៀងផ្ទាត់ពាក្យសម្ងាត់បច្ចុប្បន្ន',
        'Chinese': '验证当前密码',
      },

      'verify': {'English': 'Verify', 'Khmer': 'ផ្ទៀងផ្ទាត់', 'Chinese': '验证'},

      'email_change_not_allowed': {
        'English': 'Email change is not allowed for this account.',
        'Khmer': 'ការផ្លាស់ប្តូរអ៊ីមែលមិនត្រូវបានអនុញ្ញាតសម្រាប់គណនីនេះទេ។',
        'Chinese': '此账户不允许更改电子邮件地址。',
      },

      'unable_to_update_email': {
        'English': 'Unable to update email.',
        'Khmer': 'មិនអាចធ្វើបច្ចុប្បន្នភាពអ៊ីមែលបានទេ។',
        'Chinese': '无法更新电子邮件地址。',
      },

      'set_transfer_pin': {
        'English': 'Set Transfer PIN',
        'Khmer': 'កំណត់ PIN ផ្ទេរប្រាក់',
        'Chinese': '设置转账 PIN',
      },

      'create_transfer_pin': {
        'English': 'Create Transfer PIN',
        'Khmer': 'បង្កើត PIN ផ្ទេរប្រាក់',
        'Chinese': '创建转账 PIN',
      },

      'create_transfer_pin_description': {
        'English':
            'Create a 6-digit PIN that will be required when you transfer money.',
        'Khmer': 'បង្កើត PIN 6 ខ្ទង់ ដែលត្រូវប្រើនៅពេលអ្នកផ្ទេរប្រាក់។',
        'Chinese': '创建一个 6 位数 PIN，转账时需要使用此 PIN。',
      },

      'transfer_pin': {
        'English': 'Transfer PIN',
        'Khmer': 'PIN ផ្ទេរប្រាក់',
        'Chinese': '转账 PIN',
      },

      'confirm_transfer_pin': {
        'English': 'Confirm Transfer PIN',
        'Khmer': 'បញ្ជាក់ PIN ផ្ទេរប្រាក់',
        'Chinese': '确认转账 PIN',
      },

      'continue_to_dashboard': {
        'English': 'Continue to Dashboard',
        'Khmer': 'បន្តទៅផ្ទាំងគ្រប់គ្រង',
        'Chinese': '继续进入控制面板',
      },

      'transfer_pin_6_digits': {
        'English': 'Transfer PIN must contain 6 digits.',
        'Khmer': 'PIN ផ្ទេរប្រាក់ត្រូវមាន 6 ខ្ទង់។',
        'Chinese': '转账 PIN 必须包含 6 位数字。',
      },

      'confirm_6_digit_pin': {
        'English': 'Please confirm your 6-digit PIN.',
        'Khmer': 'សូមបញ្ជាក់ PIN 6 ខ្ទង់របស់អ្នក។',
        'Chinese': '请确认您的 6 位数 PIN。',
      },

      'pins_do_not_match': {
        'English': 'PINs do not match.',
        'Khmer': 'PIN មិនត្រូវគ្នាទេ។',
        'Chinese': 'PIN 不匹配。',
      },

      'unable_save_transfer_pin': {
        'English': 'Unable to save Transfer PIN. Please try again.',
        'Khmer': 'មិនអាចរក្សាទុក PIN ផ្ទេរប្រាក់បានទេ។ សូមព្យាយាមម្តងទៀត។',
        'Chinese': '无法保存转账 PIN。请再试一次。',
      },

      'user_profile_not_found': {
        'English': 'User profile not found. Please try again.',
        'Khmer': 'រកមិនឃើញប្រវត្តិរូបអ្នកប្រើប្រាស់ទេ។ សូមព្យាយាមម្តងទៀត។',
        'Chinese': '未找到用户资料。请再试一次。',
      },

      'unable_complete_registration': {
        'English': 'Unable to complete registration. Please try again.',
        'Khmer': 'មិនអាចបញ្ចប់ការចុះឈ្មោះបានទេ។ សូមព្យាយាមម្តងទៀត។',
        'Chinese': '无法完成注册。请再试一次。',
      },

      'transfer_pin_required': {
        'English': 'Transfer PIN Required',
        'Khmer': 'ត្រូវការ PIN ផ្ទេរប្រាក់',
        'Chinese': '需要转账 PIN',
      },

      'create_transfer_pin_required_message': {
        'English':
            'You need to create a 6-digit Transfer PIN before you can send money.',
        'Khmer':
            'អ្នកត្រូវបង្កើត PIN ផ្ទេរប្រាក់ 6 ខ្ទង់ មុនពេលអ្នកអាចផ្ទេរប្រាក់បាន។',
        'Chinese': '您需要创建一个 6 位数转账 PIN 才能转账。',
      },

      'enter_all_6_digits': {
        'English': 'Please enter all 6 digits.',
        'Khmer': 'សូមបញ្ចូលលេខទាំង 6 ខ្ទង់។',
        'Chinese': '请输入完整的 6 位数字。',
      },

      'incorrect_transfer_pin': {
        'English': 'Incorrect Transfer PIN.',
        'Khmer': 'PIN ផ្ទេរប្រាក់មិនត្រឹមត្រូវទេ។',
        'Chinese': '转账 PIN 不正确。',
      },

      'enter_transfer_pin': {
        'English': 'Enter Transfer PIN',
        'Khmer': 'បញ្ចូល PIN ផ្ទេរប្រាក់',
        'Chinese': '输入转账 PIN',
      },

      'enter_transfer_pin_description': {
        'English': 'Enter your 6-digit PIN to confirm this transfer.',
        'Khmer': 'បញ្ចូល PIN 6 ខ្ទង់របស់អ្នក ដើម្បីបញ្ជាក់ការផ្ទេរប្រាក់នេះ។',
        'Chinese': '请输入您的 6 位数 PIN 以确认此次转账。',
      },

      'verify_pin': {
        'English': 'Verify PIN',
        'Khmer': 'ផ្ទៀងផ្ទាត់ PIN',
        'Chinese': '验证 PIN',
      },

      'change_transfer_pin': {
        'English': 'Change Transfer PIN',
        'Khmer': 'ប្តូរ PIN ផ្ទេរប្រាក់',
        'Chinese': '更改转账 PIN',
      },

      'change_transfer_pin_description': {
        'English': 'Change your 6-digit PIN used to confirm money transfers.',
        'Khmer': 'ប្តូរ PIN 6 ខ្ទង់ដែលប្រើសម្រាប់បញ្ជាក់ការផ្ទេរប្រាក់។',
        'Chinese': '更改用于确认转账的 6 位数 PIN。',
      },

      'current_transfer_pin': {
        'English': 'Current Transfer PIN',
        'Khmer': 'PIN ផ្ទេរប្រាក់បច្ចុប្បន្ន',
        'Chinese': '当前转账 PIN',
      },

      'new_transfer_pin': {
        'English': 'New Transfer PIN',
        'Khmer': 'PIN ផ្ទេរប្រាក់ថ្មី',
        'Chinese': '新的转账 PIN',
      },

      'confirm_new_transfer_pin': {
        'English': 'Confirm New Transfer PIN',
        'Khmer': 'បញ្ជាក់ PIN ផ្ទេរប្រាក់ថ្មី',
        'Chinese': '确认新的转账 PIN',
      },

      'save_new_pin': {
        'English': 'Save New PIN',
        'Khmer': 'រក្សាទុក PIN ថ្មី',
        'Chinese': '保存新 PIN',
      },

      'current_transfer_pin_6_digits': {
        'English': 'Current Transfer PIN must contain 6 digits.',
        'Khmer': 'PIN ផ្ទេរប្រាក់បច្ចុប្បន្នត្រូវមាន 6 ខ្ទង់។',
        'Chinese': '当前转账 PIN 必须包含 6 位数字。',
      },

      'new_transfer_pin_6_digits': {
        'English': 'New Transfer PIN must contain 6 digits.',
        'Khmer': 'PIN ផ្ទេរប្រាក់ថ្មីត្រូវមាន 6 ខ្ទង់។',
        'Chinese': '新的转账 PIN 必须包含 6 位数字。',
      },

      'confirm_new_transfer_pin_6_digits': {
        'English': 'Please confirm your new 6-digit PIN.',
        'Khmer': 'សូមបញ្ជាក់ PIN ថ្មី 6 ខ្ទង់របស់អ្នក។',
        'Chinese': '请确认您的新 6 位数 PIN。',
      },

      'new_transfer_pins_do_not_match': {
        'English': 'New PINs do not match.',
        'Khmer': 'PIN ថ្មីមិនត្រូវគ្នាទេ។',
        'Chinese': '新的 PIN 不匹配。',
      },

      'new_pin_same_as_old': {
        'English': 'New PIN must be different from your current PIN.',
        'Khmer': 'PIN ថ្មីត្រូវតែខុសពី PIN បច្ចុប្បន្ន។',
        'Chinese': '新 PIN 必须与当前 PIN 不同。',
      },

      'incorrect_current_transfer_pin': {
        'English': 'Current Transfer PIN is incorrect.',
        'Khmer': 'PIN ផ្ទេរប្រាក់បច្ចុប្បន្នមិនត្រឹមត្រូវទេ។',
        'Chinese': '当前转账 PIN 不正确。',
      },

      'unable_to_change_transfer_pin': {
        'English': 'Unable to change Transfer PIN. Please try again.',
        'Khmer': 'មិនអាចប្តូរ PIN ផ្ទេរប្រាក់បានទេ។ សូមព្យាយាមម្តងទៀត។',
        'Chinese': '无法更改转账 PIN。请再试一次。',
      },

      'transfer_pin_changed_successfully': {
        'English': 'Transfer PIN changed successfully.',
        'Khmer': 'បានប្តូរ PIN ផ្ទេរប្រាក់ដោយជោគជ័យ។',
        'Chinese': '转账 PIN 修改成功。',
      },

      'user_not_found': {
        'English': 'User not found.',
        'Khmer': 'រកមិនឃើញអ្នកប្រើប្រាស់ទេ។',
        'Chinese': '未找到用户。',
      },

      'forgot_transfer_pin': {
        'English': 'Forgot Transfer PIN?',
        'Khmer': 'ភ្លេច PIN ផ្ទេរប្រាក់?',
        'Chinese': '忘记转账 PIN？',
      },

      'reset_transfer_pin': {
        'English': 'Reset Transfer PIN',
        'Khmer': 'កំណត់ PIN ផ្ទេរប្រាក់ឡើងវិញ',
        'Chinese': '重置转账 PIN',
      },

      'reset_transfer_pin_description': {
        'English': 'Create a new 6-digit PIN after verifying your email.',
        'Khmer': 'បង្កើត PIN ថ្មី 6 ខ្ទង់ បន្ទាប់ពីផ្ទៀងផ្ទាត់អ៊ីមែលរបស់អ្នក។',
        'Chinese': '验证您的电子邮件后，创建新的 6 位数 PIN。',
      },

      'unable_to_send_pin_reset_code': {
        'English': 'Unable to send the PIN reset code. Please try again.',
        'Khmer': 'មិនអាចផ្ញើលេខកូដកំណត់ PIN ឡើងវិញបានទេ។ សូមព្យាយាមម្តងទៀត។',
        'Chinese': '无法发送 PIN 重置验证码。请再试一次。',
      },

      'transfer_pin_reset_successfully': {
        'English': 'Transfer PIN reset successfully.',
        'Khmer': 'បានកំណត់ PIN ផ្ទេរប្រាក់ឡើងវិញដោយជោគជ័យ។',
        'Chinese': '转账 PIN 重置成功。',
      },

      'bill_payment': {
        'English': 'Bill Payment',
        'Khmer': 'ការទូទាត់វិក្កយបត្រ',
        'Chinese': '账单支付',
      },
      'payment': {'English': 'Payment', 'Khmer': 'ការទូទាត់', 'Chinese': '支付'},
      'electricity': {
        'English': 'Electricity',
        'Khmer': 'អគ្គិសនី',
        'Chinese': '电费',
      },
      'water': {'English': 'Water', 'Khmer': 'ទឹក', 'Chinese': '水费'},
      'garbage': {'English': 'Garbage', 'Khmer': 'សំរាម', 'Chinese': '垃圾费'},
      'phone_bill': {
        'English': 'Phone Bill',
        'Khmer': 'វិក្កយបត្រទូរស័ព្ទ',
        'Chinese': '电话费',
      },
      'customer_id': {
        'English': 'Customer ID',
        'Khmer': 'លេខសម្គាល់អតិថិជន',
        'Chinese': '客户编号',
      },

      'enter_customer_id': {
        'English': 'Enter Customer ID',
        'Khmer': 'បញ្ចូលលេខសម្គាល់អតិថិជន',
        'Chinese': '请输入客户编号',
      },
      'enter_phone_number': {
        'English': 'Enter Phone Number',
        'Khmer': 'បញ្ចូលលេខទូរស័ព្ទ',
        'Chinese': '请输入电话号码',
      },
      'check_bill': {
        'English': 'Check Bill',
        'Khmer': 'ពិនិត្យវិក្កយបត្រ',
        'Chinese': '查询账单',
      },

      'payment_successful': {
        'English': 'Payment Successful',
        'Khmer': 'ការទូទាត់បានជោគជ័យ',
        'Chinese': '付款成功',
      },

      'no_unpaid_bills': {
        'English': 'No Unpaid Bills Found',
        'Khmer': 'រកមិនឃើញវិក្កយបត្រដែលមិនទាន់បង់ប្រាក់ទេ',
        'Chinese': '未找到未支付的账单',
      },

      'loading': {
        'English': 'Loading...',
        'Khmer': 'កំពុងផ្ទុក...',
        'Chinese': '加载中...',
      },
      'select_bill_type': {
        'English': 'Select Bill Type',
        'Khmer': 'ជ្រើសរើសប្រភេទវិក្កយបត្រ',
        'Chinese': '选择账单类型',
      },

      'payment_confirmation_message': {
        'English': 'Are you sure you want to make this payment?',
        'Khmer': 'តើអ្នកប្រាកដថាចង់ធ្វើការទូទាត់នេះឬទេ?',
        'Chinese': '确定要进行此付款吗？',
      },

      'pay_your_bills': {
        'English': 'Pay your bills',
        'Khmer': 'ទូទាត់វិក្កយបត្ររបស់អ្នក',
        'Chinese': '支付您的账单',
      },
      'utilities': {
        'English': 'Utilities',
        'Khmer': 'សេវាសាធារណៈ',
        'Chinese': '公共事业',
      },

      'utility_type': {
        'English': 'Utility type',
        'Khmer': 'ប្រភេទសេវាសាធារណៈ',
        'Chinese': '公共事业类型',
      },
      'select_utility': {
        'English': 'Select utility',
        'Khmer': 'ជ្រើសរើសសេវាសាធារណៈ',
        'Chinese': '选择公共事业',
      },
      'choose_utility': {
        'English': 'Choose utility',
        'Khmer': 'ជ្រើសរើសសេវា',
        'Chinese': '选择服务',
      },

      'electricity_bill': {
        'English': 'Electricity bill',
        'Khmer': 'វិក្កយបត្រអគ្គិសនី',
        'Chinese': '电费账单',
      },
      'water_bill': {
        'English': 'Water bill',
        'Khmer': 'វិក្កយបត្រទឹក',
        'Chinese': '水费账单',
      },
      'garbage_bill': {
        'English': 'Garbage bill',
        'Khmer': 'វិក្កយបត្រសំរាម',
        'Chinese': '垃圾费账单',
      },

      'enter_utility_customer_id': {
        'English': 'Enter your utility customer ID',
        'Khmer': 'បញ្ចូលលេខសម្គាល់អតិថិជនសេវាសាធារណៈ',
        'Chinese': '请输入公共事业客户编号',
      },
      'find_unpaid_bill': {
        'English': 'Find unpaid bill',
        'Khmer': 'ស្វែងរកវិក្កយបត្រដែលមិនទាន់បង់',
        'Chinese': '查找未支付账单',
      },
      'searching': {
        'English': 'Searching...',
        'Khmer': 'កំពុងស្វែងរក...',
        'Chinese': '正在搜索...',
      },
      'confirm_bill_details': {
        'English': 'Confirm bill details',
        'Khmer': 'បញ្ជាក់ព័ត៌មានវិក្កយបត្រ',
        'Chinese': '确认账单详情',
      },
      'utility': {
        'English': 'Utility',
        'Khmer': 'សេវាសាធារណៈ',
        'Chinese': '公共事业',
      },

      'unpaid': {'English': 'Unpaid', 'Khmer': 'មិនទាន់បង់', 'Chinese': '未支付'},
      'amount_due': {
        'English': 'Amount due',
        'Khmer': 'ចំនួនទឹកប្រាក់ត្រូវបង់',
        'Chinese': '应付金额',
      },
      'review_complete': {
        'English': 'Review complete',
        'Khmer': 'បានពិនិត្យរួចរាល់',
        'Chinese': '查看完毕',
      },
      'mobile_phone_bill': {
        'English': 'Mobile phone bill',
        'Khmer': 'វិក្កយបត្រទូរស័ព្ទចល័ត',
        'Chinese': '手机话费',
      },
      'phone_payment_instructions': {
        'English':
            'Enter the phone number and amount to prepare a payment preview.',
        'Khmer': 'បញ្ចូលលេខទូរស័ព្ទ និងចំនួនទឹកប្រាក់ ដើម្បីមើលការទូទាត់ជាមុន។',
        'Chinese': '输入电话号码和金额以预览付款。',
      },

      'phone_number_example': {
        'English': 'e.g. 011123456',
        'Khmer': 'ឧ. 011123456',
        'Chinese': '例如：011123456',
      },
      'operator_not_recognized': {
        'English': 'Operator not recognized',
        'Khmer': 'មិនស្គាល់ក្រុមហ៊ុនទូរស័ព្ទ',
        'Chinese': '无法识别运营商',
      },
      'detected_operator': {
        'English': 'Detected operator: {operator}',
        'Khmer': 'ក្រុមហ៊ុនទូរស័ព្ទដែលបានរកឃើញ៖ {operator}',
        'Chinese': '识别到的运营商：{operator}',
      },
      'amount_usd': {
        'English': 'Amount (USD)',
        'Khmer': 'ចំនួនទឹកប្រាក់ (ដុល្លារអាមេរិក)',
        'Chinese': '金额（美元）',
      },

      'preview_phone_payment': {
        'English': 'Preview phone payment',
        'Khmer': 'មើលការទូទាត់ទូរស័ព្ទជាមុន',
        'Chinese': '预览电话付款',
      },
      'enter_customer_id_error': {
        'English': 'Please enter your customer ID.',
        'Khmer': 'សូមបញ្ចូលលេខសម្គាល់អតិថិជនរបស់អ្នក។',
        'Chinese': '请输入您的客户编号。',
      },
      'no_matching_unpaid_bill': {
        'English': 'No matching unpaid bill found in sample data.',
        'Khmer':
            'រកមិនឃើញវិក្កយបត្រដែលមិនទាន់បង់ត្រូវគ្នាក្នុងទិន្នន័យសាកល្បងទេ។',
        'Chinese': '在示例数据中未找到匹配的未支付账单。',
      },
      'found_unpaid_bills': {
        'English': 'Found {count} unpaid bill(s).',
        'Khmer': 'រកឃើញវិក្កយបត្រមិនទាន់បង់ចំនួន {count}។',
        'Chinese': '找到 {count} 张未支付账单。',
      },
      'preview_only_no_payment': {
        'English':
            'Preview only. No payment was made or wallet balance deducted.',
        'Khmer':
            'សម្រាប់មើលជាមុនប៉ុណ្ណោះ។ មិនមានការទូទាត់ ឬកាត់ប្រាក់ពីកាបូបឡើយ។',
        'Chinese': '仅供预览。未进行付款，也未扣除钱包余额。',
      },
      'sample_data_notice': {
        'English': 'This is sample data. Real payment is not enabled.',
        'Khmer': 'នេះជាទិន្នន័យសាកល្បង។ មិនទាន់អាចទូទាត់ពិតប្រាកដបានទេ។',
        'Chinese': '这是示例数据，真实付款功能尚未启用。',
      },
      'phone_payment_preview': {
        'English': 'Phone payment preview',
        'Khmer': 'ការមើលការទូទាត់ទូរស័ព្ទជាមុន',
        'Chinese': '电话付款预览',
      },
      'enter_supported_phone': {
        'English': 'Enter a supported phone number.',
        'Khmer': 'សូមបញ្ចូលលេខទូរស័ព្ទដែលគាំទ្រ។',
        'Chinese': '请输入受支持的电话号码。',
      },
      'enter_valid_amount': {
        'English': 'Enter a valid amount greater than zero.',
        'Khmer': 'សូមបញ្ចូលចំនួនទឹកប្រាក់ត្រឹមត្រូវដែលធំជាងសូន្យ។',
        'Chinese': '请输入大于零的有效金额。',
      },
      'close': {'English': 'Close', 'Khmer': 'បិទ', 'Chinese': '关闭'},
      'pay_phone': {
        'English': 'Phone: {phone}',
        'Khmer': 'លេខទូរស័ព្ទ៖ {phone}',
        'Chinese': '电话号码：{phone}',
      },
      'pay_operator': {
        'English': 'Operator: {operator}',
        'Khmer': 'ក្រុមហ៊ុនទូរស័ព្ទ៖ {operator}',
        'Chinese': '运营商：{operator}',
      },
      'pay_amount': {
        'English': 'Amount: {amount}',
        'Khmer': 'ចំនួនទឹកប្រាក់៖ {amount}',
        'Chinese': '金额：{amount}',
      },
      'demo_mode_notice': {
        'English':
            'Demo mode: this screen uses sample bill data. It does not contact utility companies or deduct funds from your wallet.',
        'Khmer':
            'របៀបសាកល្បង៖ អេក្រង់នេះប្រើទិន្នន័យវិក្កយបត្រគំរូ។ វាមិនភ្ជាប់ទៅក្រុមហ៊ុនសេវាសាធារណៈ ឬកាត់ប្រាក់ពីកាបូបរបស់អ្នកទេ។',
        'Chinese': '演示模式：此页面使用示例账单数据，不会联系公共事业公司，也不会扣除钱包余额。',
      },
      'utilities_and_phone_payments': {
        'English': 'Utilities and mobile phone payments',
        'Khmer': 'ការទូទាត់សេវាសាធារណៈ និងទូរស័ព្ទចល័ត',
        'Chinese': '公共事业及手机付款',
      },

      'sample_customer_test_notice': {
        'English':
            'Sample test: customer ID CUS1001 has electricity, water, and garbage bills. This data is stored locally in this screen.',
        'Khmer':
            'ការសាកល្បង៖ លេខសម្គាល់អតិថិជន CUS1001 មានវិក្កយបត្រអគ្គិសនី ទឹក និងសំរាម។ ទិន្នន័យនេះត្រូវបានរក្សាទុកក្នុងអេក្រង់នេះប៉ុណ្ណោះ។',
        'Chinese': '示例测试：客户编号 CUS1001 有电费、水费和垃圾费账单。这些数据仅存储在此页面中。',
      },
      'phone_payment_not_enabled': {
        'English': 'Preview only. No money has been deducted.',
        'Khmer': 'សម្រាប់មើលជាមុនប៉ុណ្ណោះ។ មិនមានការកាត់ប្រាក់ទេ។',
        'Chinese': '仅供预览，尚未扣款。',
      },

      'top_up': {
        'English': 'Top-Up',
        'Khmer': 'បញ្ចូលលុយទូរស័ព្ទ',
        'Chinese': '手机充值',
      },

      'phone_top_up': {
        'English': 'Phone_Top-Up',
        'Khmer': 'បញ្ចូលលុយទូរស័ព្ទ',
        'Chinese': '手机充值',
      },

      'bill_already_paid': {
        'English': 'This bill has already been paid.',
        'Khmer': 'វិក្កយបត្រនេះបានបង់រួចហើយ។',
        'Chinese': '此账单已支付。',
      },
      'customer_id_not_found': {
        'English': 'Customer ID not found. Please check and try again.',
        'Khmer': 'រកមិនឃើញលេខសម្គាល់អតិថិជនទេ។ សូមពិនិត្យម្តងទៀត។',
        'Chinese': '未找到客户编号，请检查后重试。',
      },

      'phone_top_up_sign_in_required': {
        'English': 'Please sign in before making a top-up.',
        'Khmer': 'សូមចូលគណនី មុនពេលបញ្ចូលទឹកប្រាក់តាមទូរស័ព្ទ។',
        'Chinese': '请先登录，然后再进行手机充值。',
      },
      'phone_top_up_amount_invalid': {
        'English': 'Enter an amount between {minimum} and {maximum}.',
        'Khmer': 'សូមបញ្ចូលចំនួនទឹកប្រាក់ចាប់ពី {minimum} ដល់ {maximum}។',
        'Chinese': '请输入 {minimum} 至 {maximum} 之间的金额。',
      },
      'confirm_phone_top_up': {
        'English': 'Confirm Phone Top-Up',
        'Khmer': 'បញ្ជាក់ការបញ្ចូលទឹកប្រាក់ទូរស័ព្ទ',
        'Chinese': '确认手机充值',
      },
      'provider_label': {
        'English': 'Provider: {provider}',
        'Khmer': 'ក្រុមហ៊ុនទូរស័ព្ទ៖ {provider}',
        'Chinese': '运营商：{provider}',
      },
      'phone_number_label': {
        'English': 'Phone number: {phone}',
        'Khmer': 'លេខទូរស័ព្ទ៖ {phone}',
        'Chinese': '电话号码：{phone}',
      },
      'amount_label': {
        'English': 'Amount: {amount}',
        'Khmer': 'ចំនួនទឹកប្រាក់៖ {amount}',
        'Chinese': '金额：{amount}',
      },
      'phone_top_up_balance_notice': {
        'English': 'This amount will be deducted from your E-Wallet balance.',
        'Khmer': 'ចំនួនទឹកប្រាក់នេះនឹងត្រូវកាត់ចេញពីសមតុល្យ E-Wallet របស់អ្នក។',
        'Chinese': '该金额将从您的电子钱包余额中扣除。',
      },
      'confirm_and_pay': {
        'English': 'Confirm and Pay',
        'Khmer': 'បញ្ជាក់ និងទូទាត់',
        'Chinese': '确认并支付',
      },
      'phone_top_up_success': {
        'English': 'Payment recorded successfully. Reference: {reference}',
        'Khmer': 'ការទូទាត់ត្រូវបានកត់ត្រាដោយជោគជ័យ។ លេខយោង៖ {reference}',
        'Chinese': '付款记录成功。参考编号：{reference}',
      },

      'invalid_cambodian_phone_number': {
        'English': 'Enter a valid Cambodian phone number.',
        'Khmer': 'សូមបញ្ចូលលេខទូរស័ព្ទកម្ពុជាដែលត្រឹមត្រូវ។',
        'Chinese': '请输入有效的柬埔寨电话号码。',
      },

      'utility_sign_in_required': {
        'English': 'Please sign in again before making a payment.',
        'Khmer': 'សូមចូលគណនីម្តងទៀត មុនពេលធ្វើការទូទាត់។',
        'Chinese': '请重新登录后再进行付款。',
      },
      'utility_amount_invalid': {
        'English': 'Enter an amount between {minimum} and {maximum}.',
        'Khmer': 'សូមបញ្ចូលចំនួនទឹកប្រាក់ចាប់ពី {minimum} ដល់ {maximum}។',
        'Chinese': '请输入 {minimum} 至 {maximum} 之间的金额。',
      },
      'utility_customer_id_required': {
        'English': 'Customer ID is required.',
        'Khmer': 'សូមបញ្ចូលលេខសម្គាល់អតិថិជន។',
        'Chinese': '客户编号为必填项。',
      },
      'utility_type_invalid': {
        'English': 'Invalid utility type.',
        'Khmer': 'ប្រភេទសេវាសាធារណៈមិនត្រឹមត្រូវ។',
        'Chinese': '公用事业类型无效。',
      },
      'utility_unpaid_bill_exists': {
        'English':
            'This customer already has an unpaid {type} bill. Update that bill instead.',
        'Khmer':
            'អតិថិជននេះមានវិក្កយបត្រ {type} ដែលមិនទាន់បានបង់រួចហើយ។ សូមធ្វើបច្ចុប្បន្នភាពវិក្កយបត្រនោះ។',
        'Chinese': '该客户已有一张未支付的{type}账单，请直接更新该账单。',
      },
      'utility_status_invalid': {
        'English': 'Status must be paid or unpaid.',
        'Khmer': 'ស្ថានភាពត្រូវតែជា បានបង់ ឬ មិនទាន់បានបង់។',
        'Chinese': '状态必须为已支付或未支付。',
      },
      'utility_bill_id_invalid': {
        'English': 'Invalid bill ID.',
        'Khmer': 'លេខសម្គាល់វិក្កយបត្រមិនត្រឹមត្រូវ។',
        'Chinese': '账单编号无效。',
      },
      'utility_bill_not_found': {
        'English': 'This bill no longer exists.',
        'Khmer': 'វិក្កយបត្រនេះលែងមានទៀតហើយ។',
        'Chinese': '该账单已不存在。',
      },
      'utility_paid_bill_delete_denied': {
        'English':
            'Paid bills cannot be deleted. Keep them for transaction history.',
        'Khmer':
            'មិនអាចលុបវិក្កយបត្រដែលបានបង់រួចទេ។ សូមរក្សាទុកវាសម្រាប់ប្រវត្តិប្រតិបត្តិការ។',
        'Chinese': '已支付的账单不能删除，请保留以供查看交易记录。',
      },
      'utility_multiple_unpaid_bills': {
        'English':
            'Multiple unpaid bills were found. Please contact the administrator.',
        'Khmer':
            'រកឃើញវិក្កយបត្រដែលមិនទាន់បានបង់ច្រើន។ សូមទាក់ទងអ្នកគ្រប់គ្រង។',
        'Chinese': '发现多张未支付的账单，请联系管理员。',
      },
      'utility_wallet_not_found': {
        'English': 'Your wallet could not be found.',
        'Khmer': 'រកមិនឃើញកាបូបអេឡិចត្រូនិករបស់អ្នកទេ។',
        'Chinese': '找不到您的电子钱包。',
      },
      'utility_bill_already_paid': {
        'English': 'This bill has already been paid.',
        'Khmer': 'វិក្កយបត្រនេះត្រូវបានបង់រួចហើយ។',
        'Chinese': '该账单已经支付。',
      },
      'utility_insufficient_balance': {
        'English': 'Insufficient E-Wallet balance.',
        'Khmer': 'សមតុល្យ E-Wallet របស់អ្នកមិនគ្រប់គ្រាន់ទេ។',
        'Chinese': '电子钱包余额不足。',
      },
      'utility_phone_prefix_not_configured': {
        'English': 'The phone prefix {prefix} is not configured yet.',
        'Khmer':
            'បុព្វបទលេខទូរស័ព្ទ {prefix} មិនទាន់ត្រូវបានកំណត់រចនាសម្ព័ន្ធទេ។',
        'Chinese': '电话号码前缀 {prefix} 尚未配置。',
      },

      'phone_top_up_successful': {
        'English': 'Phone Top-Up Successful',
        'Khmer': 'ការបញ្ចូលទឹកប្រាក់ទូរស័ព្ទបានជោគជ័យ',
        'Chinese': '手机充值成功',
      },

      'phone_top_up_recorded_successfully': {
        'English':
            'Phone top-up of \${amount} for {person} was recorded successfully.',
        'Khmer':
            'ការបញ្ចូលទឹកប្រាក់តាមទូរស័ព្ទចំនួន \${amount} សម្រាប់ {person} ត្រូវបានកត់ត្រាដោយជោគជ័យ។',
        'Chinese': '为{person}充值的金额为 \${amount}，已成功记录。',
      },

      'utility_bill_payment_successful': {
        'English': 'Utility Bill Payment Successful',
        'Khmer': 'ការទូទាត់វិក្កយបត្រសេវាសាធារណៈបានជោគជ័យ',
        'Chinese': '公用事业账单支付成功',
      },
      'utility_bill_payment_notification_message': {
        'English': '{bill} payment of {amount} was successful.',
        'Khmer': 'ការទូទាត់ {bill} ចំនួន {amount} បានជោគជ័យ។',
        'Chinese': '{bill}支付金额为{amount}，支付成功。',
      },
      'utility_bill': {
        'English': 'Utility Bill',
        'Khmer': 'វិក្កយបត្រសេវាសាធារណៈ',
        'Chinese': '公用事业账单',
      },

      'utility_bill_payment_title': {
        'English': 'Utility Bill Payment',
        'Khmer': 'ការទូទាត់វិក្កយបត្រសេវាសាធារណៈ',
        'Chinese': '公用事业账单支付',
      },
      'phone_top_up_title': {
        'English': 'Phone Top-Up',
        'Khmer': 'ការបញ្ចូលទឹកប្រាក់ទូរស័ព្ទ',
        'Chinese': '手机充值',
      },
      'electricity_bill_payment_title': {
        'English': 'Electricity Bill Payment',
        'Khmer': 'ការទូទាត់វិក្កយបត្រអគ្គិសនី',
        'Chinese': '电费缴纳',
      },
      'water_bill_payment_title': {
        'English': 'Water Bill Payment',
        'Khmer': 'ការទូទាត់វិក្កយបត្រទឹក',
        'Chinese': '水费缴纳',
      },
      'garbage_bill_payment_title': {
        'English': 'Garbage Bill Payment',
        'Khmer': 'ការទូទាត់ថ្លៃសេវាប្រមូលសំរាម',
        'Chinese': '垃圾处理费缴纳',
      },
      'review_and_pay': {
        'English': 'Review and Pay',
        'Khmer': 'ពិនិត្យ និងបង់ប្រាក់',
        'Chinese': '审核并付款',
      },
      'e_wallet_amount_deducted_message': {
        'English': 'The amount will be deducted from your E-Wallet balance.',
        'Khmer': 'ចំនួនទឹកប្រាក់នឹងត្រូវកាត់ចេញពីសមតុល្យ E-Wallet របស់អ្នក។',
        'Chinese': '该金额将从您的电子钱包余额中扣除。',
      },

      'utility_bill_paid_successfully': {
        'English': '{utility} bill paid successfully.',
        'Khmer': 'វិក្កយបត្រ{utility}ត្រូវបានបង់ដោយជោគជ័យ។',
        'Chinese': '{utility}账单已成功支付。',
      },

      'reference_label': {
        'English': 'Reference: {reference}',
        'Khmer': 'លេខយោង៖ {reference}',
        'Chinese': '参考编号：{reference}',
      },

      'add_money_request_submitted': {
        'English':
            'Your Add Money request has been submitted and is pending admin approval.',
        'Khmer':
            'សំណើបញ្ចូលប្រាក់របស់អ្នកត្រូវបានដាក់ស្នើ ហើយកំពុងរង់ចាំការអនុម័តពីអ្នកគ្រប់គ្រង។',
        'Chinese': '您的充值申请已提交，正在等待管理员审核。',
      },

      'qr_payment': {
        'English': 'QR Payment',
        'Khmer': 'ការទូទាត់តាម QR',
        'Chinese': '二维码支付',
      },

      'receipt_required': {
        'English': 'Please select your payment receipt.',
        'Khmer': 'សូមជ្រើសរើសបង្កាន់ដៃទូទាត់ប្រាក់របស់អ្នក។',
        'Chinese': '请选择您的付款凭证。',
      },

      'choose_receipt': {
        'English': 'Choose Payment Receipt',
        'Khmer': 'ជ្រើសរើសបង្កាន់ដៃទូទាត់ប្រាក់',
        'Chinese': '选择付款凭证',
      },

      'replace_receipt': {
        'English': 'Replace Receipt',
        'Khmer': 'ប្តូរបង្កាន់ដៃ',
        'Chinese': '更换凭证',
      },

      'receipt_selected': {
        'English': 'Selected receipt',
        'Khmer': 'បង្កាន់ដៃដែលបានជ្រើសរើស',
        'Chinese': '已选择的凭证',
      },

      'receipt_upload_failed': {
        'English': 'Unable to select or upload the receipt. Please try again.',
        'Khmer': 'មិនអាចជ្រើសរើស ឬបង្ហោះបង្កាន់ដៃបានទេ។ សូមព្យាយាមម្តងទៀត។',
        'Chinese': '无法选择或上传付款凭证，请重试。',
      },

      'qr_payment_instructions': {
        'English':
            'Scan the QR code to pay, then select a screenshot or photo of your payment receipt. Your request will remain pending until an administrator reviews it.',
        'Khmer':
            'ស្កេន QR Code ដើម្បីទូទាត់ប្រាក់ បន្ទាប់មកជ្រើសរើសរូបថត ឬរូបថតអេក្រង់នៃបង្កាន់ដៃទូទាត់ប្រាក់។ សំណើរបស់អ្នកនឹងរង់ចាំរហូតដល់អ្នកគ្រប់គ្រងពិនិត្យ។',
        'Chinese': '扫描二维码完成付款，然后选择付款凭证的照片或截图。您的申请将在管理员审核前保持待处理状态。',
      },

      'withdraw_request_submitted': {
        'English':
            'Your withdrawal request has been submitted and is pending admin approval.',
        'Khmer':
            'សំណើដកប្រាក់របស់អ្នកត្រូវបានដាក់ស្នើ ហើយកំពុងរង់ចាំការអនុម័តពីអ្នកគ្រប់គ្រង។',
        'Chinese': '您的提现申请已提交，正在等待管理员审核。',
      },

      'your_request_awaiting_approval': {
        'English': 'Your request is awaiting approval.',
        'Khmer': 'សំណើរបស់អ្នកកំពុងរង់ចាំការអនុម័ត។',
        'Chinese': '您的请求正在等待审批。',
      },

      'your_transfer_completed_successfully': {
        'English': 'Your transfer was completed successfully.',
        'Khmer': 'ការផ្ទេរប្រាក់របស់អ្នកបានបញ្ចប់ដោយជោគជ័យ។',
        'Chinese': '您的转账已成功完成。',
      },

      'add_money_request_pending_title': {
        'English': 'Add Money Pending',
        'Khmer': 'ការបញ្ចូលប្រាក់កំពុងរង់ចាំ',
        'Chinese': '充值申请待审批',
      },
      'add_money_request_approved_title': {
        'English': 'Add Money Approved',
        'Khmer': 'ការបញ្ចូលប្រាក់ត្រូវបានអនុម័ត',
        'Chinese': '充值申请已批准',
      },
      'add_money_request_rejected_title': {
        'English': 'Add Money Rejected',
        'Khmer': 'ការបញ្ចូលប្រាក់ត្រូវបានបដិសេធ',
        'Chinese': '充值申请已拒绝',
      },
      'withdraw_money_request_pending_title': {
        'English': 'Withdrawal Pending',
        'Khmer': 'ការដកប្រាក់កំពុងរង់ចាំ',
        'Chinese': '提现申请待审批',
      },
      'withdraw_money_request_approved_title': {
        'English': 'Withdrawal Approved',
        'Khmer': 'ការដកប្រាក់ត្រូវបានអនុម័ត',
        'Chinese': '提现申请已批准',
      },
      'withdraw_money_request_rejected_title': {
        'English': 'Withdrawal Rejected',
        'Khmer': 'ការដកប្រាក់ត្រូវបានបដិសេធ',
        'Chinese': '提现申请已拒绝',
      },

      'add_money_request_pending_message': {
        'English':
            'Your Add Money request for {amount} is pending admin approval.',
        'Khmer':
            'សំណើបញ្ចូលប្រាក់ចំនួន {amount} របស់អ្នកកំពុងរង់ចាំការអនុម័តពីអ្នកគ្រប់គ្រង។',
        'Chinese': '您的 {amount} 充值申请正在等待管理员审批。',
      },
      'add_money_request_approved_message': {
        'English': 'Your Add Money request for {amount} was approved.',
        'Khmer': 'សំណើបញ្ចូលប្រាក់ចំនួន {amount} របស់អ្នកត្រូវបានអនុម័ត។',
        'Chinese': '您的 {amount} 充值申请已获批准。',
      },
      'add_money_request_rejected_message': {
        'English': 'Your Add Money request for {amount} was rejected.',
        'Khmer': 'សំណើបញ្ចូលប្រាក់ចំនួន {amount} របស់អ្នកត្រូវបានបដិសេធ។',
        'Chinese': '您的 {amount} 充值申请已被拒绝。',
      },
      'withdraw_money_request_pending_message': {
        'English':
            'Your withdrawal request for {amount} is pending admin approval.',
        'Khmer':
            'សំណើដកប្រាក់ចំនួន {amount} របស់អ្នកកំពុងរង់ចាំការអនុម័តពីអ្នកគ្រប់គ្រង។',
        'Chinese': '您的 {amount} 提现申请正在等待管理员审批。',
      },
      'withdraw_money_request_approved_message': {
        'English': 'Your withdrawal request for {amount} was approved.',
        'Khmer': 'សំណើដកប្រាក់ចំនួន {amount} របស់អ្នកត្រូវបានអនុម័ត។',
        'Chinese': '您的 {amount} 提现申请已获批准。',
      },
      'withdraw_money_request_rejected_message': {
        'English': 'Your withdrawal request for {amount} was rejected.',
        'Khmer': 'សំណើដកប្រាក់ចំនួន {amount} របស់អ្នកត្រូវបានបដិសេធ។',
        'Chinese': '您的 {amount} 提现申请已被拒绝。',
      },
      'boss_access': {
        'English': 'Boss Access',
        'Khmer': 'សិទ្ធិជាថៅកែ',
        'Chinese': '老板权限',
      },

      'request_boss_access': {
        'English': 'Request Boss Access',
        'Khmer': 'ស្នើសុំសិទ្ធិជាថៅកែ',
        'Chinese': '申请老板权限',
      },

      'boss_access_description': {
        'English': 'Request approval to create and manage your own business.',
        'Khmer':
            'ស្នើសុំការអនុម័តដើម្បីបង្កើត និងគ្រប់គ្រងអាជីវកម្មផ្ទាល់ខ្លួន។',
        'Chinese': '申请批准，以创建和管理自己的企业。',
      },

      'boss_request_submitted': {
        'English': 'Your Boss access request has been submitted.',
        'Khmer': 'សំណើសុំសិទ្ធិជាថៅកែរបស់អ្នកត្រូវបានដាក់ស្នើ។',
        'Chinese': '老板权限申请已提交。',
      },

      'boss_request_approved': {
        'English': 'Your Boss access request has been approved.',
        'Khmer': 'សំណើសុំសិទ្ធិជាថៅកែរបស់អ្នកត្រូវបានអនុម័ត។',
        'Chinese': '老板权限申请已获批准。',
      },

      'boss_request_rejected': {
        'English':
            'Your Boss access request was rejected. You can submit another request.',
        'Khmer':
            'សំណើសុំសិទ្ធិជាថៅកែរបស់អ្នកត្រូវបានបដិសេធ។ អ្នកអាចដាក់ស្នើម្ដងទៀតបាន។',
        'Chinese': '老板权限申请已被拒绝。您可以重新提交申请。',
      },

      'submit_request': {
        'English': 'Submit Request',
        'Khmer': 'ដាក់ស្នើសំណើ',
        'Chinese': '提交申请',
      },

      'manage_staff': {
        'English': 'Manage Staff',
        'Khmer': 'គ្រប់គ្រងបុគ្គលិក',
        'Chinese': '管理员工',
      },
      'add_staff': {
        'English': 'Add Staff',
        'Khmer': 'បន្ថែមបុគ្គលិក',
        'Chinese': '添加员工',
      },
      'staff_members': {
        'English': 'Staff Members',
        'Khmer': 'សមាជិកបុគ្គលិក',
        'Chinese': '员工名单',
      },
      'staff_name': {
        'English': 'Staff Name',
        'Khmer': 'ឈ្មោះបុគ្គលិក',
        'Chinese': '员工姓名',
      },
      'staff_email': {
        'English': 'Staff Email',
        'Khmer': 'អ៊ីមែលបុគ្គលិក',
        'Chinese': '员工邮箱',
      },
      'enter_staff_name': {
        'English': 'Please enter staff name.',
        'Khmer': 'សូមបញ្ចូលឈ្មោះបុគ្គលិក។',
        'Chinese': '请输入员工姓名。',
      },
      'enter_staff_email': {
        'English': 'Please enter staff email.',
        'Khmer': 'សូមបញ្ចូលអ៊ីមែលបុគ្គលិក។',
        'Chinese': '请输入员工邮箱。',
      },
      'staff_added_successfully': {
        'English': 'Staff account created successfully.',
        'Khmer': 'បានបង្កើតគណនីបុគ្គលិកដោយជោគជ័យ។',
        'Chinese': '员工账户创建成功。',
      },
      'no_staff_members': {
        'English': 'No staff members yet.',
        'Khmer': 'មិនទាន់មានបុគ្គលិកនៅឡើយទេ។',
        'Chinese': '目前还没有员工。',
      },
      'send_password_setup_email': {
        'English': 'Send Password Setup Email',
        'Khmer': 'ផ្ញើអ៊ីមែលកំណត់ពាក្យសម្ងាត់',
        'Chinese': '发送密码设置邮件',
      },
      'staff_email_sent': {
        'English': 'Password setup email sent successfully.',
        'Khmer': 'បានផ្ញើអ៊ីមែលកំណត់ពាក្យសម្ងាត់ដោយជោគជ័យ។',
        'Chinese': '密码设置邮件已成功发送。',
      },
      'staff_status': {
        'English': 'Status',
        'Khmer': 'ស្ថានភាព',
        'Chinese': '状态',
      },
      'active': {
        'English': 'Active', 
        'Khmer': 'សកម្ម', 
        'Chinese': '启用'},
    };

    return translations[key]?[language] ?? translations[key]?['English'] ?? key;
  }

  static String getWithValues(String key, Map<String, String> values) {
    String text = get(key);

    values.forEach((key, value) {
      text = text.replaceAll('{$key}', value);
    });

    return text;
  }
}

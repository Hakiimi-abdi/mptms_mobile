const kOfficialHeader = false;

const kVerifyBaseUrl = 'https://your-project.web.app';

const kCity = 'Kismayo';

String verifyUrl(String receiptNo) =>
    '$kVerifyBaseUrl/?receipt=${Uri.encodeComponent(receiptNo)}';

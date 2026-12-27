{ ... }:
{
  # /run/agenix/<file name>에 해당 암호화된 age 파일을 복호화해서 위치하게 만든다.
  age.secrets = {
    jenkins-admin-password.file = ../../secrets/jenkins-admin-password.age;
    ios-build-match-password.file = ../../secrets/ios-build-match-password.age;
    jenkins-gitea-webhook-token.file = ../../secrets/jenkins-gitea-webhook-token.age;
    appstore-connect-api-key.file = ../../secrets/appstore-connect-api-key.age;
  };
}

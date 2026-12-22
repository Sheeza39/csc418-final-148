pipeline {
  agent any
  triggers { pollSCM('H/2 * * * *') }
  options { disableConcurrentBuilds() }
  environment { APP = 'shopcalc-148' }
  stages {
    stage('Build') { steps { sh 'mvn -B clean compile' } }
    stage('Test') {
      steps { sh 'mvn -B test' }
      post { always { junit 'target/surefire-reports/*.xml' } }
    }
    stage('Package') {
      steps {
        sh 'mvn -B package -DskipTests'
        archiveArtifacts artifacts: 'target/shopcalc.jar', fingerprint: true
      }
    }
    stage('Image') { steps { sh 'docker build -t "$APP:$BUILD_NUMBER" .' } }
    stage('Approval') {
      steps { timeout(time: 10, unit: 'MINUTES') { input message: 'Replace ShopCalc on 8148?' } }
    }
    stage('Deploy') {
      steps {
        sh '''
          if docker container inspect "$APP" >/dev/null 2>&1; then
            docker stop "$APP"
            docker rm "$APP"
          fi
          docker run -d --name "$APP" -p 8148:8080 -e REG_NO=SP23-BSE-148 "$APP:$BUILD_NUMBER"
        '''
      }
    }
    stage('Smoke') {
      steps {
        sh '''
          curl -fsS --retry 8 --retry-connrefused --retry-delay 1 http://localhost:8148/health
          for pair in 5:35 10:65; do
            actual=$(curl -fsS "http://localhost:8148/score?x=${pair%:*}")
            test "$actual" = "${pair#*:}" || exit 1
          done
        '''
      }
    }
  }
  post {
    success { echo 'ShopCalc passed both smoke checks.' }
    failure { echo 'ShopCalc failed. Check the first failed stage.' }
    cleanup {
      sh '''
        for tag in $(docker image ls "$APP" --format '{{.Tag}}' | grep -E '^[0-9]+$'); do
          if [ "$tag" -lt "$BUILD_NUMBER" ] && [ -z "$(docker ps -aq --filter ancestor=$APP:$tag)" ]; then
            docker image rm "$APP:$tag" || echo "Retained $tag"
          fi
        done
      '''
    }
  }
}

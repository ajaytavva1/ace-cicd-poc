pipeline {
  agent any

  environment {
    IMAGE     = 'ace-cicd-poc'
    TAG       = "${env.BUILD_NUMBER}"
    CONTAINER = 'ace-cicd-poc'
  }

  stages {
    stage('Checkout') {
      steps { checkout scm }
    }

    stage('Build image (compile BAR)') {
      steps { sh 'docker build -t $IMAGE:$TAG -t $IMAGE:latest .' }
    }

    stage('Archive BAR') {
      steps {
        sh '''
          docker create --name bar-$TAG $IMAGE:$TAG
          docker cp bar-$TAG:/home/aceuser/ace_cicd_poc.bar ace_cicd_poc.bar
          docker rm bar-$TAG
        '''
        archiveArtifacts artifacts: 'ace_cicd_poc.bar'
      }
    }

    stage('Deploy') {
      steps {
        sh '''
          docker rm -f $CONTAINER || true
          docker run -d --name $CONTAINER --restart unless-stopped -p 7800:7800 -p 7600:7600 $IMAGE:$TAG
        '''
      }
    }

    stage('Smoke test') {
      steps {
        sh '''
          for i in $(seq 1 30); do
            if curl -sf -X POST -H "Content-Type: application/json" -d '{"hello":"ace"}' http://localhost:7800/ace_cicd_service; then
              echo; echo "Smoke test passed"; exit 0
            fi
            sleep 5
          done
          echo "Smoke test failed"; docker logs --tail 50 $CONTAINER; exit 1
        '''
      }
    }
  }

  post {
    always { sh 'docker image prune -f' }
  }
}

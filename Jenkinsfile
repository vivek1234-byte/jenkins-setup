pipeline {
    agent any

    // 4. Poll SCM: check GitHub every 2 minutes; build only when a new commit is found
    triggers {
        pollSCM('H/2 * * * *')
    }

    environment {
        // CHANGE THESE
        DOCKERHUB_USER = 'your-dockerhub-username'
        GIT_REPO_URL   = 'https://github.com/vivek1234-byte/jenkins-setup.git'

        IMAGE_NAME     = "${DOCKERHUB_USER}/nginx-student-app"
        IMAGE_TAG      = "${BUILD_NUMBER}"
        CONTAINER_NAME = 'nginx-student-app'
        APP_PORT       = '8080'
    }

    options {
        timestamps()
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    stages {

        stage('Checkout Source Code') {
            steps {
                git branch: 'main', url: "${GIT_REPO_URL}"
                sh 'ls -l'
            }
        }

        stage('Build Docker Image') {
            steps {
                sh '''
                    docker build -t ${IMAGE_NAME}:${IMAGE_TAG} .
                    docker tag ${IMAGE_NAME}:${IMAGE_TAG} ${IMAGE_NAME}:latest
                '''
            }
        }

        stage('Push Image to Docker Hub') {
            steps {
                // 'dockerhub-creds' = Username/Password credential stored in Jenkins
                withCredentials([usernamePassword(credentialsId: 'dockerhub-creds',
                                                  usernameVariable: 'DH_USER',
                                                  passwordVariable: 'DH_PASS')]) {
                    sh '''
                        echo "$DH_PASS" | docker login -u "$DH_USER" --password-stdin
                        docker push ${IMAGE_NAME}:${IMAGE_TAG}
                        docker push ${IMAGE_NAME}:latest
                    '''
                }
            }
        }

        stage('Deploy Container on Port 8080') {
            steps {
                sh '''
                    docker rm -f ${CONTAINER_NAME} || true
                    docker run -d --name ${CONTAINER_NAME} \
                        --restart unless-stopped \
                        -p ${APP_PORT}:80 \
                        ${IMAGE_NAME}:${IMAGE_TAG}
                    docker ps --filter name=${CONTAINER_NAME}
                '''
            }
        }

        stage('Verify Website with curl') {
            steps {
                sh '''
                    for i in 1 2 3 4 5; do
                        if curl -fsS http://localhost:${APP_PORT} > /tmp/page.html; then
                            echo "Website is UP on port ${APP_PORT}"
                            grep -i "Roll Number" /tmp/page.html
                            exit 0
                        fi
                        echo "Waiting for container... ($i)"
                        sleep 3
                    done
                    echo "Website is NOT reachable"
                    exit 1
                '''
            }
        }
    }

    post {
        always {
            sh 'docker logout || true'
            sh 'docker image prune -f || true'
        }
        success {
            echo "Deployment successful: http://<EC2-PUBLIC-IP>:${APP_PORT}"
        }
        failure {
            echo 'Pipeline failed. Check the console output.'
        }
    }
}

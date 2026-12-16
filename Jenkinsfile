pipeline {
    agent any

    tools {
        maven 'maven'
    }

    environment {
        my_aws_credential = credentials('aws-cred')
        AWS_REGION = 'us-west-2'
        AWS_ACCOUNT_ID = '905772075566'
        ECR_REPO = '905772075566.dkr.ecr.us-west-2.amazonaws.com/student'
        EKS_CLUSTER = 'my-eks-cluster'
        S3_BUCKET = 'mayurcbzzz.space'
        IMAGE_TAG = "${BUILD_NUMBER}"
    }

    stages {
        stage('Git Checkout') {
            steps {
                git branch: 'main', url: 'https://github.com/mayurpandit25/student-management-v2.git'
            }
        }

        stage('Code Linting') {
            steps {
                sh 'mvn checkstyle:check'
            }
        }

        stage('Compile') {
            steps {
                sh 'mvn clean compile'
            }
        }

        stage('Unit Testing') {
            steps {
                sh 'mvn test'

                junit allowEmptyResults: true,
                    testResults: '**/target/surefire-reports/*.xml'
            }
        }

        stage('Build') {
            steps {
                sh 'mvn package -DskipTests'
            }
        }

        stage('Archive Artifact') {
            steps {
                archiveArtifacts artifacts: '**/target/*.war', fingerprint: true
            }
        }

        stage('Upload Artifact to S3') {
            steps {
                sh '''
                    aws s3 cp target/*.war s3://${S3_BUCKET}/Artifacts/student-${BUILD_NUMBER}.war --region ${AWS_REGION}
                '''
            }
        }

        stage('SonarQube Analysis') {
            steps {
                withSonarQubeEnv('sonar') {
                    sh 'mvn sonar:sonar'
                }
            }
        }

        stage('Quality Gate') {
            steps {
                timeout(time: 5, unit: 'MINUTES') {
                    waitForQualityGate abortPipeline: true
                }
            }
        }

        stage('Trivy Filesystem Scan') {
            steps {
                sh '''
                    trivy fs --severity HIGH,CRITICAL --exit-code 0 .
                '''
            }
        }

        stage('Docker Build') {
            steps {
                sh '''
                    docker build --no-cache -t student:${IMAGE_TAG} .
                '''
            }
        }

        stage('Trivy Image Scan') {
            steps {
                sh '''
                    trivy image --scanners vuln --severity HIGH,CRITICAL --exit-code 0 student:${IMAGE_TAG}
                '''
            }
        }

        stage('Docker Deployment') {
            steps {
                sh '''
                    docker rm -f student-container || true
                    docker run -d --name student-container -p 8081:8080 student:${IMAGE_TAG}
                    sleep 15
                '''
            }
        }

        stage('Push Image to ECR') {
            steps {
                sh '''
                    aws ecr get-login-password --region ${AWS_REGION} | docker login --username AWS --password-stdin ${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com
                    docker tag student:${IMAGE_TAG} ${ECR_REPO}:${IMAGE_TAG}
                    docker push ${ECR_REPO}:${IMAGE_TAG}
                '''
            }
        }

        stage('Manual Approval') {
            steps {
                timeout(time: 5, unit: 'MINUTES') {
                    input(
                        message: 'Docker deployment completed. Approve Kubernetes deployment?',
                        ok: 'Approve Deployment',
                        submitter: 'admin,devops-team'
                    )
                }
            }
        }

        stage('Deploy to EKS') {
            steps {
                sh '''
                    aws eks update-kubeconfig --name ${EKS_CLUSTER} --region ${AWS_REGION}
                    sed -i "s|image: .*|image: ${ECR_REPO}:${IMAGE_TAG}|" k8s/deployment.yaml
                    kubectl apply -f k8s/
                '''
            }
        }

        stage('Verify Deployment') {
            steps {
                sh '''
                    kubectl get deployments
                    kubectl get pods -o wide
                    kubectl get svc -o wide
                    kubectl get hpa
                '''
            }
        }
    }

    post {
        success {
            echo 'CI/CD Pipeline Executed Successfully!'
        }

        failure {
            echo 'CI/CD Pipeline Failed!'
        }

        always {
            echo 'Pipeline Execution Completed.'
        }
    }
}

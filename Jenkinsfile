pipeline {
    agent any

    tools {
        maven 'maven'
    }

    environment {
        my_aws_credential = credentials('aws-cred')
        AWS_REGION = 'ap-south-1'
        AWS_ACCOUNT_ID = '905772075566'
        ECR_REPO = '905772075566.dkr.ecr.ap-south-1.amazonaws.com/student-green'
        EKS_CLUSTER = 'my-eks-cluster'
        S3_BUCKET = 'blue-pipeline-bucket'
        IMAGE_TAG = "green-${BUILD_NUMBER}"
    }

    stages {

        stage('Git Checkout') {
            steps {
                git branch: 'main',
                    url: 'https://github.com/mayurpandit25/student-management-v2.git'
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

                junit allowEmptyResults: false,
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
                archiveArtifacts artifacts: '**/target/*.war',
                    fingerprint: true
            }
        }

        stage('Upload Artifact to S3') {
            steps {
                sh '''
                    aws s3 cp target/*.war \
                    s3://${S3_BUCKET}/Green/Artifacts/student-${BUILD_NUMBER}.war \
                    --region ${AWS_REGION}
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
                    trivy image --scanners vuln \
                    --severity HIGH,CRITICAL \
                    --exit-code 0 student:${IMAGE_TAG}
                '''
            }
        }

        stage('Docker Deployment') {
            steps {
                sh '''
                    docker rm -f student-green-container || true

                    docker run -d \
                    -p 8082:8080 \
                    --name student-green-container \
                    student:${IMAGE_TAG}

                    sleep 15
                    docker ps
                '''
            }
        }

        stage('Push Image to ECR') {
            steps {
                sh '''
                    aws ecr get-login-password \
                    --region ${AWS_REGION} | docker login \
                    --username AWS \
                    --password-stdin ${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com

                    docker tag student:${IMAGE_TAG} ${ECR_REPO}:${IMAGE_TAG}
                    docker push ${ECR_REPO}:${IMAGE_TAG}
                '''
            }
        }

        stage('Deploy Green Environment to EKS') {
            steps {
                sh '''
                    aws eks update-kubeconfig --name ${EKS_CLUSTER} --region ${AWS_REGION}
                    sed -i "s|IMAGE_PLACEHOLDER|${ECR_REPO}:${IMAGE_TAG}|" k8s/deployment.yaml
                    kubectl apply -f k8s/
                '''
            }
        }

        stage('Verify Green Deployment') {
            steps {
                sh '''
                    kubectl rollout status deployment/student-green --timeout=180s
                    kubectl get deployment student-green
                    kubectl get pods -l version=green -o wide
                    kubectl get svc student-green-svc
                    kubectl get hpa student-green-hpa
                    echo "Green Image:"
                    kubectl get deployment student-green -o=jsonpath='{.spec.template.spec.containers[*].image}'
                '''
            }
        }
    }

    post {
        success {
            echo 'Green Environment CI/CD Pipeline Executed Successfully!'
        }

        failure {
            echo 'Green Environment CI/CD Pipeline Failed!'
        }

        always {
            echo 'Green Pipeline Execution Completed.'
        }
    }
}
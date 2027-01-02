// Testing automatic deployment through GitHub webhook
pipeline {
    agent any

    options {
        disableConcurrentBuilds()
    }

    environment {
        AWS_REGION = 'us-east-1'
        AWS_ACCOUNT_ID = '887324469551'
        ECR_REPOSITORY = 'motor-insurance'
        ECR_REGISTRY = '887324469551.dkr.ecr.us-east-1.amazonaws.com'
        IMAGE_TAG = "${BUILD_NUMBER}"
    }

    stages {

        stage('Checkout') {
            steps {
                echo 'Motor Insurance source code checked out'
            }
        }

        stage('Validate') {
            steps {
                sh 'test -f application/app.py'
                sh 'test -f application/requirements.txt'
                sh 'test -f application/Dockerfile'
                echo 'Application files validated'
            }
        }

        stage('Docker Build') {
            steps {
                sh 'docker build -t motor-insurance:${BUILD_NUMBER} -f application/Dockerfile application'
            }
        }

        stage('ECR Login') {
            steps {
                sh '''
                    aws ecr get-login-password --region $AWS_REGION | \
                    docker login --username AWS --password-stdin $ECR_REGISTRY
                '''
            }
        }

        stage('Docker Tag') {
            steps {
                sh '''
                    docker tag motor-insurance:${BUILD_NUMBER} \
                    ${ECR_REGISTRY}/${ECR_REPOSITORY}:${BUILD_NUMBER}

                    docker tag motor-insurance:${BUILD_NUMBER} \
                    ${ECR_REGISTRY}/${ECR_REPOSITORY}:latest
                '''
            }
        }

        stage('Docker Push') {
            steps {
                sh '''
                    docker push ${ECR_REGISTRY}/${ECR_REPOSITORY}:${BUILD_NUMBER}

                    docker push ${ECR_REGISTRY}/${ECR_REPOSITORY}:latest
                '''
            }
        }
               stage('Deploy to APP') {
            steps {
                sh '''
                    APP_INSTANCE_ID="i-04b0cf3d8a844b72c"

                    COMMAND_ID=$(aws ssm send-command \
                        --region "$AWS_REGION" \
                        --instance-ids "$APP_INSTANCE_ID" \
                        --document-name "AWS-RunShellScript" \
                        --parameters 'commands=[
                        "aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 887324469551.dkr.ecr.us-east-1.amazonaws.com",
                        "docker pull 887324469551.dkr.ecr.us-east-1.amazonaws.com/motor-insurance:latest",
                        "docker stop motor-insurance-app || true",
                        "docker rm motor-insurance-app || true",
                        "docker run -d --name motor-insurance-app --restart unless-stopped -p 8081:8080 887324469551.dkr.ecr.us-east-1.amazonaws.com/motor-insurance:latest"
                        ]' \
                        --query "Command.CommandId" \
                        --output text)

                    aws ssm wait command-executed \
                        --region "$AWS_REGION" \
                        --command-id "$COMMAND_ID" \
                        --instance-id "$APP_INSTANCE_ID"

                    echo "Application deployment completed."
                '''
            }
        } 
    }

    post {
        success {
            echo 'Motor Insurance CI/CD Pipeline completed successfully!'
        }

        failure {
            echo 'Motor Insurance CI/CD Pipeline failed. Check console output.'
        }
    }
}

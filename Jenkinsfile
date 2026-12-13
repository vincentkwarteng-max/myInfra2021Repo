
pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        TF_IN_AUTOMATION = 'true'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
                sh 'mkdir -p security-reports'
            }
        }

        stage('Terraform Init') {
            steps {
                sh 'terraform init -backend=false -input=false'
            }
        }

        stage('Terraform Format') {
            steps {
                sh 'terraform fmt -check -recursive'
            }
        }

        stage('Terraform Validate') {
            steps {
                sh 'terraform validate'
            }
        }

        stage('Checkov Security Scan') {
            steps {
                sh '''
                    checkov -d . \
                    --framework terraform \
                    --compact \
                    --soft-fail \
                    > security-reports/checkov-report.txt

                    cat security-reports/checkov-report.txt
                '''
            }
        }

        stage('Trivy IaC Scan') {
            steps {
                sh '''
                    trivy config . \
                    --exit-code 0 \
                    --format table \
                    --output security-reports/trivy-iac-report.txt

                    cat security-reports/trivy-iac-report.txt
                '''
            }
        }

        stage('Secret Scanning') {
            steps {
                sh '''
                    trivy fs . \
                    --scanners secret \
                    --exit-code 1 \
                    --format table \
                    --output security-reports/secret-scan-report.txt
                '''
            }
        }
    }

    post {
        always {
            archiveArtifacts artifacts: 'security-reports/*.txt',
                             allowEmptyArchive: true
        }

        success {
            echo 'Pipeline execution completed successfully.'
        }

        failure {
            echo 'Pipeline failed. Review security reports and console output.'
        }
    }
}

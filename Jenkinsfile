pipeline {
    agent any

    parameters {
        choice(name: 'ACTION', choices: ['deploy', 'destroy'],
               description: 'deploy = tout créer/déployer, destroy = détruire l\'infrastructure Azure')
    }

    environment {
        DH_USER  = 'youssefamri8'
        IMAGE    = "${DH_USER}/iac-app"
        TAG      = "${BUILD_NUMBER}"
        K8S_URL  = 'http://192.168.56.10:30080'
    }

    triggers { pollSCM('H/2 * * * *') }   // vérifie GitHub toutes les 2 min

    options {
        timeout(time: 30, unit: 'MINUTES')
        disableConcurrentBuilds()
        timestamps()
    }

    stages {
        stage('1. Checkout (Jenkins clone le code)') {
            steps {
                checkout scm
                sh 'git log -1 --oneline'
            }
        }

        stage('2. Build image Docker') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                sh 'docker build --build-arg VERSION=$TAG -t $IMAGE:$TAG -t $IMAGE:latest app/'
            }
        }

        stage('3. Test image') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                sh '''
                    docker rm -f test-app-$TAG 2>/dev/null || true
                    docker run -d --name test-app-$TAG -p 8090:80 $IMAGE:$TAG
                    sleep 3
                    curl -sf http://localhost:8090/health
                    curl -s http://localhost:8090 | grep "Version : <b>$TAG</b>"
                '''
            }
            post { always { sh 'docker rm -f test-app-$TAG || true' } }
        }

        stage('4. Push Docker Hub') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                withCredentials([usernamePassword(credentialsId: 'dockerhub',
                                 usernameVariable: 'DH_LOGIN', passwordVariable: 'DH_PASS')]) {
                    sh '''
                        echo "$DH_PASS" | docker login -u "$DH_LOGIN" --password-stdin
                        docker push $IMAGE:$TAG
                        docker push $IMAGE:latest
                    '''
                }
            }
        }

        stage('5. Terraform (crée les ressources Azure)') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                withCredentials([file(credentialsId: 'azure-sp-env', variable: 'AZ_ENV')]) {
                    sh '''
                        . "$AZ_ENV"
                        cd terraform
                        terraform init -input=false
                        terraform apply -auto-approve -input=false
                        terraform output -raw public_ip > ../vm_ip.txt
                    '''
                }
                sh 'echo "IP de la VM Azure : $(cat vm_ip.txt)"'
            }
        }

        stage('6. Ansible (configure le serveur)') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                withCredentials([file(credentialsId: 'iac-ssh-key', variable: 'SSH_KEY')]) {
                    sh '''
                        cd ansible
                        ansible web -m ansible.builtin.wait_for_connection -a "timeout=300" --private-key "$SSH_KEY"
                        ansible-playbook playbook.yml --private-key "$SSH_KEY" -e app_tag=$TAG
                    '''
                }
            }
        }

        stage('7. Déploiement Kubernetes') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                sh '''
                    kubectl apply -f k8s/namespace.yaml
                    kubectl -n iac get secret admin-auth >/dev/null || { echo "Secret admin-auth manquant !"; exit 1; }
                    kubectl apply -f k8s/configmap.yaml -f k8s/deployment.yaml -f k8s/service.yaml
                    kubectl -n iac set image deployment/iac-app iac-app=$IMAGE:$TAG
                    kubectl -n iac rollout status deployment/iac-app --timeout=180s
                    kubectl -n iac get pods -o wide
                '''
            }
        }

        stage('8. Tests finaux') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                sh '''
                    VM_IP=$(cat vm_ip.txt)
                    echo "== Test Azure (http://$VM_IP) =="
                    curl -sf http://$VM_IP/health
                    curl -s http://$VM_IP | grep "Version : <b>$TAG</b>"
                    echo "== Test Kubernetes ($K8S_URL) =="
                    curl -sf $K8S_URL/health
                    curl -s $K8S_URL | grep "Version : <b>$TAG</b>"
                    echo "== Test sécurité : /admin sans mot de passe doit renvoyer 401 =="
                    test "$(curl -s -o /dev/null -w '%{http_code}' $K8S_URL/admin/)" = "401"
                '''
            }
        }

        stage('Destroy (détruire Azure)') {
            when { expression { params.ACTION == 'destroy' } }
            steps {
                withCredentials([file(credentialsId: 'azure-sp-env', variable: 'AZ_ENV')]) {
                    sh '''
                        . "$AZ_ENV"
                        cd terraform
                        terraform init -input=false
                        terraform destroy -auto-approve -input=false
                    '''
                }
            }
        }
    }

    post {
        success {
            script {
                if (params.ACTION == 'deploy') {
                    echo "✅ Déploiement réussi – version ${env.TAG}"
                    echo "Azure      : http://${readFile('vm_ip.txt').trim()}"
                    echo "Kubernetes : ${env.K8S_URL}"
                } else {
                    echo '✅ Infrastructure Azure détruite'
                }
            }
        }
        failure { echo '❌ Le pipeline a échoué – voir l\'étape en rouge dans Stage View' }
        always {
            sh 'docker logout || true'
            sh 'docker rmi $IMAGE:$TAG $IMAGE:latest 2>/dev/null || true'
        }
    }
}

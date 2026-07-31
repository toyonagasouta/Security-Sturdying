#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <arpa/inet.h>
#include <pthread.h> //スレッドを使う為に追加

#define PORT 5000
#define BUF_SIZE 1024

//各スレッドに渡す情報を纏める構造体
// (pthread_createにはvoid* 1個しか渡せないため、複数の値を渡す場合は纏める必要がある。)
typedef struct {
    int client_fd;
    struct sockaddr_in client_addr;
} client_info_t;

//各クライアントとの会話を担当する関数(スレッドで実行される)
void *handle_client(void *arg) {
    client_info_t *info = (client_info_t *)arg;
    int client_fd = info->client_fd;
    struct sockaddr_in client_addr = info->client_addr;
    free(info); //mallocで確保した分は不要なので解散

    char buffer[BUF_SIZE];
    char ip_str[INET_ADDRSTRLEN];
    inet_ntop(AF_INET, &client_addr.sin_addr, ip_str, sizeof(ip_str));
    int port = ntohs(client_addr.sin_port);

    printf("[+] Connected by %s;%d\n" , ip_str, port);

    while (1) {
        ssize_t bytes_received = recv(client_fd, buffer, BUF_SIZE, 0);

        if (bytes_received < 0) {
            perror("recv failed");
            break;
        }

        if (bytes_received = 0) {
            printf("[-] %s:%d disconnected. \n" , ip_str,port);
            break;
        }

        buffer[bytes_received] = '\0';

        if (strcmp(buffer, "quit") == 0) {
            printf("[-] %s:%d requested to quit. \n", ip_str,port);
            break;
        }

        printf("[%s:%d] Received: %s\n", ip_str, port, buffer);
        send(client_fd, buffer, bytes_received, 0);
    }

    close(client_fd);
    return NULL;
}

int main(){
    int server_fd;
    struct sockaddr_in server_addr;

    server_fd = socket(AF_INET, SOCK_STREAM, 0);
    if(server_fd < 0) {
        perror("socket failed");
        exit(EXIT_FAILURE);
    }

    int opt = 1;
    setsockopt(server_fd, SOL_SOCKET, SO_REUSEADDR, &opt,sizeof(opt));

    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_addr.s_addr = INADDR_ANY;
    server_addr.sin_port = htons(PORT);

    if (bind(server_fd, (struct sockaddr *)&server_addr, sizeof(server_addr)) < 0){
        perror("bind failed");
        close(server_fd);
        exit(EXIT_FAILURE);
    }

    if(listen(server_fd , 5) < 0) {
        perror("listen failed");
        close(server_fd);
        exit(EXIT_FAILURE);
    }

    printf("Listening on port %d...\n", PORT);

    // ---メインループ：accept()
    while (1) {
        client_info_t *info = malloc(sizeof(client_info_t));
        if (info == NULL) {
            perror("malloc failed");
            continue;
        }

        socklen_t client_len = sizeof(info->client_addr);
        info->client_fd = accept(server_fd,
        (struct sockaddr *)&info->client_addr , &client_len);

        if (info->client_fd <0 ) {
            perror("accept failed");
            free(info);
            continue;
        }

        pthread_t tid;
        if (pthread_create(&tid, NULL, handle_client, info) != 0) {
            perror("pthread_create failed");
            close(info->client_fd);
            free(info);
            continue;
        }

        //スレッド終了時にリソースを自動解放させる
        pthread_detach(tid);
    }

    close(server_fd);
    return 0;
}
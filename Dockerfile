# CUDA 12.8 + cuDNN 8.9.7 이미지 기반
# 현재 이미지 용량 21.2GB, 너무 커서 경량화 필요.
# harbor.mgmt.ixai.ai/aivops/trt_burner   0.0.1       40a219f6696e   6 minutes ago    21.2GB
# harbor에 표기되는건 생각보다 무지 작음. 11.32GiB
FROM nvidia/cuda:12.8.0-devel-ubuntu22.04

# 필수 도구 설치
RUN apt-get update
RUN apt-get install -y wget
RUN apt-get install -y build-essential
RUN apt-get install -y python3 python3-pip
RUN apt-get install -y libprotobuf-dev
RUN apt-get install -y protobuf-compiler
    
RUN apt-get clean

WORKDIR /app

## TensorRT 다운로드. # 따로 로그인해서 다운로드 인증토큰 얻어야 함. ci/cd는 불가
## 호스트에서 미리 처리해 둠.
# RUN wget -O TensorRT.tar.gz "https://developer.nvidia.com/downloads/compute/machine-learning/tensorrt/10.8.0/tars/TensorRT-10.8.0.43.Linux.x86_64-gnu.cuda-12.8.tar.gz"
# RUN tar -xzvf TensorRT.tar.gz
# RUN rm TensorRT.tar.gz

# TensorRT 파일들을 복사
COPY TensorRT-10.8.0.43/include/ /usr/include/
COPY TensorRT-10.8.0.43/bin/trtexec /usr/local/bin/
COPY TensorRT-10.8.0.43/lib/ /usr/local/lib/

# 큰 파일들(700MB+)을 tmp 폴더에서 복사 (host에서 미리 옮겨둠)
COPY TensorRT-10.8.0.43/tmp/libnvinfer_builder_resource.so.10.8.0 /usr/local/lib/
COPY TensorRT-10.8.0.43/tmp/libnvinfer_builder_resource_win.so.10.8.0 /usr/local/lib/
COPY TensorRT-10.8.0.43/tmp/libnvinfer_lean_static.a /usr/local/lib/
COPY TensorRT-10.8.0.43/tmp/libnvinfer_static.a /usr/local/lib/

RUN chmod +x /usr/local/bin/trtexec
RUN ldconfig

# Python 패키지 설치
RUN pip3 install numpy
RUN pip3 install onnx
RUN pip3 install onnxruntime

# 환경 변수 설정
ENV PATH=/usr/local/bin:$PATH
ENV LD_LIBRARY_PATH=/usr/local/lib:/usr/local/cuda/lib64:$LD_LIBRARY_PATH
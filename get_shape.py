
import onnx
import argparse

def get_shape(onnx_path):
    m = onnx.load(onnx_path)
    for inp in m.graph.input:
        name = inp.name
        dims = []
        for d in inp.type.tensor_type.shape.dim:
            if d.dim_value:
                dims.append(d.dim_value)
            else:
                dims.append('?')
        print("input:", name, "shape:", dims)
    return dims

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description='Get ONNX model input shapes')
    parser.add_argument('onnx_path', help='Path to the ONNX model file')
    args = parser.parse_args()
    
    get_shape(args.onnx_path)
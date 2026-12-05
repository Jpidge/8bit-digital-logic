// JP 8 Bit Full Adder — the circuit from JP.txt, written as Verilog.
// Same gates, same wiring as the phone-app build (and the Logisim rebuild):
// each bit is John's FA0 full adder — two XORs, two ANDs, one OR —
// with an XOR bank on B and the Sub switch feeding the first carry-in.
//
//   Sub = 0:  S = A + B          C8 = carry out
//   Sub = 1:  S = A - B          C8 = 1 means "no borrow" (A >= B)
//
// His own test from the canvas: 25 + 17 = 42, S = 00101010, C8 = 0.

// One bit, exactly as built in the app:
//   Xor 1: A ^ B          And 1: (A ^ B) & Cin
//   Xor 2: (A ^ B) ^ Cin  And 2: A & B
//   Or:    And1 | And2 -> Cout
module full_adder (
    input  wire A,
    input  wire B,
    input  wire Cin,
    output wire S,
    output wire Cout
);
    wire x1, a1, a2;

    xor (x1, A, B);
    xor (S,  x1, Cin);
    and (a1, x1, Cin);
    and (a2, A, B);
    or  (Cout, a1, a2);
endmodule

// Eight full adders ripple-chained, Cout of each feeding Cin of the next.
module jp_8bit_adder (
    input  wire [7:0] A,
    input  wire [7:0] B,
    input  wire       Sub,
    output wire [7:0] S,
    output wire       C8
);
    wire [7:0] Bx;   // B after the XOR bank (inverted when Sub = 1)
    wire [8:0] C;    // carry chain: C[0] is Sub itself, C[8] is C8

    assign Bx = B ^ {8{Sub}};
    assign C[0] = Sub;
    assign C8 = C[8];

    full_adder fa0 (.A(A[0]), .B(Bx[0]), .Cin(C[0]), .S(S[0]), .Cout(C[1]));
    full_adder fa1 (.A(A[1]), .B(Bx[1]), .Cin(C[1]), .S(S[1]), .Cout(C[2]));
    full_adder fa2 (.A(A[2]), .B(Bx[2]), .Cin(C[2]), .S(S[2]), .Cout(C[3]));
    full_adder fa3 (.A(A[3]), .B(Bx[3]), .Cin(C[3]), .S(S[3]), .Cout(C[4]));
    full_adder fa4 (.A(A[4]), .B(Bx[4]), .Cin(C[4]), .S(S[4]), .Cout(C[5]));
    full_adder fa5 (.A(A[5]), .B(Bx[5]), .Cin(C[5]), .S(S[5]), .Cout(C[6]));
    full_adder fa6 (.A(A[6]), .B(Bx[6]), .Cin(C[6]), .S(S[6]), .Cout(C[7]));
    full_adder fa7 (.A(A[7]), .B(Bx[7]), .Cin(C[7]), .S(S[7]), .Cout(C[8]));
endmodule

// Test bench: the checks from the blueprint, including John's own.
module jp_8bit_adder_tb;
    reg  [7:0] A, B;
    reg        Sub;
    wire [7:0] S;
    wire       C8;

    jp_8bit_adder dut (.A(A), .B(B), .Sub(Sub), .S(S), .C8(C8));

    initial begin
        Sub = 0; A = 25;  B = 17;  #10 $display("25 + 17 = %0d, C8 = %b (expect 42, 0)", S, C8);
        Sub = 1; A = 42;  B = 17;  #10 $display("42 - 17 = %0d, C8 = %b (expect 25, 1)", S, C8);
        Sub = 0; A = 255; B = 1;   #10 $display("255 + 1 = %0d, C8 = %b (expect 0, 1)", S, C8);
        Sub = 1; A = 0;   B = 1;   #10 $display("0 - 1   = %0d, C8 = %b (expect 255, 0)", S, C8);
        $finish;
    end
endmodule

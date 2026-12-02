# Braun's Multiplier for Unsigned Integer Multiplication

## Theory

Let the input integer operands be $A$ and $B$ s.t.:
$$
A = \sum_{i=0}^{N_A-1}a_i \cdot 2^i \qquad,\qquad B = \sum_{j = 0}^{N_B-1}b_j \cdot 2^j
$$
Then the product $P$ can be represented as:
$$
P = \sum_{k=0}^{N_A+N_B-1}p_k \cdot 2^k = \sum_{i=0}^{N_A-1}\sum_{j=0}^{N_B-1}(a_ib_j) \cdot 2^{i+j}
$$
Each term in the inner summation, $a_ib_j$ is considered as a partial product:
$$
pp_{ij} = a_ib_j
$$
Therefore, the algorithm of integer binary multiplication consists of two broad steps:
1. Partial product generation
2. Partial product reduction/summation

![[umul4-tree.jpeg]]
*(Fig (1) : Partial Product Tree for 4-bit X 4-bit Unsigned Multiplication)*

Step (1) is cheap and trivial. For $N_A$ and $N_B$ bit input operands, $N_A \cdot N_B$ AND gates are sufficient to generate all possible partial products. However, step (2) requires the summation of the weighted partial products, which is non-trivial. Therefore, step (2) has been the focus of micro-architectural adjustments and innovations. Partial product reduction has been achieved in widely different ways by different multiplier architectures such as array, Wallace-tree, Dadda-tree multipliers, etc. (Booth's recoding, in contrast, targets step (1) by reducing the number of partial products generated.) Architectures lie in a spectrum, with some pipelined architectures, parallel architectures and sequential, multicycle architectures.

## Braun's Array Multiplier Architecture

The Braun's multiplier reduces the entire partial product tree by compressing all the partial products in parallel, by performing paper-and-pencil shift-and-add operations of multiplication in hardware. Partial products are reduced using full adders (FAs) and half-adders (HAs) across a regular 2D grid. The output carry and sum bits of HAs and FAs are cascaded as inputs to other HAs and FAs in a repeating pattern.
![[umul4-braun-vis.jpeg]]
*(Fig (2) : Visualisation of Partial Product Tree Reduction using a Braun's Array of HAs and FAs)*

The above diagram visualises partial product reduction by absorbing partial products as input operands to HAs or FAs, for 4-bit X 4-bit specifically. However, Braun's multiplier architecture is modular and can be scaled for arbitrary input operand bit-widths (see Limitations). HAs are represented with green boxes, whereas FAs are represented with blue boxes. 

The first partial product $a_0b_0$ is passed directly as the output LSB $p_0$. The remaining partial products in the first row are reduced by $(N_A-1)$  HAs, which also swallow partial products in the second row, leaving behind the MSB of the second row $(a_{N_A-1}b_1)$ unreduced. This leftover MSB is always carried over as an operand to the leftmost adder of the next row, as shown in the diagram. Every intermediate row, between row 0 and row $(N_B-1)$, has $(N_A-1)$ FAs. At the last layer, the only remaining partial product is the leftover MSB $a_{N_A-1}b_{N_B-1}$, but the sum bits and the previous carry bits on the same row must still be compressed/reduced, which requires a final row of adders. The first adder from the right, in the final row, is always a HA, with the remaining $(N_A-2)$ adders being FAs. 

Therefore,
$$
\#FAs = 0 + (N_A-1) \cdot (N_B-2)+
(N_A-2)
$$
$$
 = N_A \cdot N_B - N_A - N_B
$$

and,

$$
\#HAs = (N_A-1) + 0 \cdot (N_B-2) + 1
$$

$$
= N_A
$$

![[umul4-braun-grid.jpeg]]
*(Fig (3) : Braun's Multiplier 2D Adder Grid with Row and Column Grid Lines and Global IDs)*

The Braun's multiplier array has a deterministic arrangement of FAs and HAs, as explained in the previous paragraph. The above diagram can, thus, provide deterministic mappings of adder row/column IDs and the partial product IDs for the input operands of each FA/HA. This adder grid and partial products conventions served as the basis for the Verilog implementation.

## Critical Path


## RTL

The Verilog implementation is in `rtl/int-mul/braun.v`, parameterised by `Na` and `Nb`. Partial products are stored as an array of vectors indexed by adder row, `pp[i][j] = a[j] & b[i]`, so `pp[i]` is the $i^{th}$ row of Fig (1). The adder grid has `Nb` rows ($i = 0 \ldots N_B-1$) and `Na-1` columns ($j = 0 \ldots N_A-2$), with global ID $i \cdot (N_A-1) + j$ as in Fig (3). Each adder at $(i, j)$ drives `s[i][j]` and `c[i][j]`.

| Row $i$ | Column $j$ | Cell | `a` | `b` | `cin` |
|---|---|---|---|---|---|
| $0$ | $0 \ldots N_A-2$ | HA | `pp[0][j+1]` | `pp[1][j]` | — |
| $1 \ldots N_B-2$ | $0 \ldots N_A-3$ | FA | `pp[i+1][j]` | `s[i-1][j+1]` | `c[i-1][j]` |
| $1 \ldots N_B-2$ | $N_A-2$ | FA | `pp[i+1][j]` | `pp[i][j+1]` | `c[i-1][j]` |
| $N_B-1$ | $0$ | HA | `c[i-1][j]` | `s[i-1][j+1]` | — |
| $N_B-1$ | $1 \ldots N_A-3$ | FA | `c[i-1][j]` | `s[i-1][j+1]` | `c[i][j-1]` |
| $N_B-1$ | $N_A-2$ | FA | `pp[i][j+1]` | `c[i-1][j]` | `c[i][j-1]` |

The leftmost column ($j = N_A-2$) takes the leftover MSB `pp[i][Na-1]` in place of a sum bit, since there is no adder to its left in the previous row.

The product bits are taken from the right edge and the bottom row of the grid:

| Product bit | Source |
|---|---|
| `p[0]` | `pp[0][0]` |
| `p[k]`, $1 \le k \le N_B-1$ | `s[k-1][0]` |
| `p[k]`, $N_B \le k \le N_A+N_B-2$ | `s[Nb-1][k-Nb]` |
| `p[Na+Nb-1]` | `c[Nb-1][Na-2]` |

## Validation

The testbench `tb/int-mul/braun_tb.v` validates the multiplier exhaustively: it applies all $2^{N_A+N_B}$ input combinations of `a` and `b` and compares `p` against the behavioural product `a * b`. The comparison uses `!==`, so X or Z outputs (e.g. from an unconnected wire) also count as errors. For each vector it prints `a b p_exp p_out err err_cnt`, followed by a final PASS/FAIL line. The 4-bit X 4-bit configuration passes all 256 vectors.

Run from the repository root:
```bash
iverilog -g2005 -Wall -s braun_tb -o braun_tb.vvp \
    tb/int-mul/braun_tb.v rtl/int-mul/braun.v rtl/util/ha.v rtl/util/fa.v
vvp braun_tb.vvp
```

## Limitations

- Requires $N_A \ge 3$ and $N_B \ge 3$; for smaller widths the row/column cases above overlap, and the adder counts no longer hold.
- Unsigned operands only.

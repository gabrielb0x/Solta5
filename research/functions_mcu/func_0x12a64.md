# func_0x12a64

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080012a64) | `0x00012a64` |
| code size | 18 B |
| region | code E (UART init/driver: 0x12d90/0x1302c) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x04c84` (0x00004c84, bl)
- 0x124c0 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  12a64:  push {r4, lr}                     
  12a66:  mov r4, r0                        
  12a68:  movs r1, #1                       
  12a6a:  movs r0, #0                       
  12a6c:  bl #0x4c84                        -> func_0x04c84
  12a70:  bl #0x124c0                       -> 0x124c0 (outside function list)
  12a74:  pop {r4, pc}                      
```

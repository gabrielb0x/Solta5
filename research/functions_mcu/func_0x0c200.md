# func_0x0c200

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000c200) | `0x0000c200` |
| code size | 12 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x09f64` (0x00009f64, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  0c200:  push {lr}                         
  0c202:  movs r3, #1                       
  0c204:  bl #0x9f64                        -> func_0x09f64
  0c208:  mov r0, r3                        
  0c20a:  pop {pc}                          
```

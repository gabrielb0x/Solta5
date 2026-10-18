# func_0x0231c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000231c) | `0x0000231c` |
| code size | 16 B |
| region | code A |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x200015fa — RAM (r2)

## Calls (callees)

- `func_0x01c60` (0x00001c60, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  0231c:  push {r4, lr}                     
  0231e:  movs r3, #1                       
  02320:  ldr r2, [pc, #8]                  -> RAM
  02322:  movs r1, #3                       
  02324:  movs r0, #8                       
  02326:  bl #0x1c60                        -> func_0x01c60
  0232a:  pop {r4, pc}                      
  ; --- literal pool @0x0232c (1 words) - OUTSIDE function bounds ---
  0232c:  .word 0x200015fa  ; RAM
```

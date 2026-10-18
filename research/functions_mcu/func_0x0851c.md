# func_0x0851c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000851c) | `0x0000851c` |
| code size | 24 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x0833c` (0x0000833c, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  0851c:  push.w {r4, r5, r6, r7, r8, lr}   
  08520:  mov r5, r0                        
  08522:  mov r4, r1                        
  08524:  mov r6, r2                        
  08526:  movs r7, #0                       
  08528:  mov r7, r6                        
  0852a:  bl #0x833c                        -> func_0x0833c
  0852e:  cbz r0, #0x8534                   
  08530:  pop.w {r4, r5, r6, r7, r8, pc}    
```

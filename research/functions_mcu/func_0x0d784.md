# func_0x0d784

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000d784) | `0x0000d784` |
| code size | 36 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x2000008c — RAM (r0)

## Calls (callees)

- `func_0x0d39c` (0x0000d39c, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  0d784:  push {r4, lr}                     
  0d786:  ldr r0, [pc, #0x20]               -> RAM
  0d788:  ldr r0, [r0]                      
  0d78a:  ubfx r0, r0, #0x11, #1            
  0d78e:  cbz r0, #0xd7a6                   
  0d790:  movs r0, #0x11                    
  0d792:  bl #0xd39c                        -> func_0x0d39c
  0d796:  cmp r0, #1                        
  0d798:  bne #0xd7a6                       
  0d79a:  ldr r0, [pc, #0xc]                -> RAM
  0d79c:  ldr r0, [r0]                      
  0d79e:  bic r0, r0, #0x20000              
  0d7a2:  ldr r1, [pc, #4]                  -> RAM
  0d7a4:  str r0, [r1]                      
  0d7a6:  pop {r4, pc}                      
  ; --- literal pool @0x0d7a8 (1 words) - OUTSIDE function bounds ---
  0d7a8:  .word 0x2000008c  ; RAM
```

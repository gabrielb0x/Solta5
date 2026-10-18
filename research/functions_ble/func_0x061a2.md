# func_0x061a2

| | |
|---|---|
| offset in file | `0x061a2` |
| vaddr (base 0x01800000) | `0x018061a2` |
 | code size | 38 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00200cb0 — RAM (r0)

## Calls (callees)

- 0x015f711a (bl, outside function list)

## Callers (callers / xrefs)

- `func_0x062ce` (bl @0x01806342)

## Disassembly

```asm
  018061a2:  push {r4, lr}                     
  018061a4:  mov r4, r0                        
  018061a6:  bl #0x15f711a                     
  018061aa:  subs r4, #0x16                    
  018061ac:  subs.w r4, r4, #0x2000            
  018061b0:  beq #0x18061b6                    
  018061b2:  cmp r4, #1                        
  018061b4:  bne #0x18061c6                    
  018061b6:  ldr r0, [pc, #0x374]              (RAM)
  018061b8:  movs r1, #0xbb                    
  018061ba:  strb r1, [r0, #0x10]!             
  018061be:  movs r1, #6                       
  018061c0:  strb r1, [r0, #0x10]              
  018061c2:  movs r1, #0x15                    
  018061c4:  strb r1, [r0, #0x17]              
  018061c6:  pop {r4, pc}                      
  ; --- literal pool @0x0652c (1 words) - OUTSIDE function bounds ---
  0652c:  .word 0x00200cb0  ; RAM
```

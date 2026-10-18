# func_0x017f4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800017f4) | `0x000017f4` |
| code size | 28 B |
| region | code A |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40020800 - peripheral (r0)

## Calls (callees)

- 0x0c644 (bl, outside function list)

## Callers (callers / xrefs)

- `func_0x016d4` (bl @0x000016de)


## Disassembly

```asm
  017f4:  push {r4, lr}                     
  017f6:  mov r4, r0                        
  017f8:  ldr r0, [pc, #0x14]               -> peripheral
  017fa:  cmp r4, r0                        
  017fc:  bne #0x180e                       
  017fe:  movs r1, #1                       
  01800:  asrs r0, r0, #0x12                
  01802:  bl #0xc644                        -> 0x0c644 (outside function list)
  01806:  movs r1, #0                       
  01808:  asrs r0, r4, #0x12                
  0180a:  bl #0xc644                        -> 0x0c644 (outside function list)
  0180e:  pop {r4, pc}                      
  ; --- literal pool @0x01810 (1 words) - OUTSIDE function bounds ---
  01810:  .word 0x40020800  ; peripheral
```

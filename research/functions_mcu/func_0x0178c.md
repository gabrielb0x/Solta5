# func_0x0178c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000178c) | `0x0000178c` |
| code size | 98 B |
| region | code A |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40020800 - peripheral (r0)

## Calls (callees)

- 0x017b2 (b, outside function list)
- 0x017b4 (b, outside function list)
- 0x017d8 (b, outside function list)
- 0x01814 (bl, outside function list)
- 0x0182a (bl, outside function list)
- 0x01840 (bl, outside function list)
- 0x01884 (bl, outside function list)
- 0x0189e (bl, outside function list)
- 0x01974 (bl, outside function list)

## Callers (callers / xrefs)

- `func_0x03034` (bl @0x00003054)
- `func_0x0c20c` (bl @0x0000c246)
- `func_0x0c20c` (bl @0x0000c27a)


## Disassembly

```asm
  0178c:  push {r4, lr}                     
  0178e:  movs r4, #0                       
  01790:  movs r1, #1                       
  01792:  ldr r0, [pc, #0x5c]               -> peripheral
  01794:  bl #0x182a                        -> 0x0182a (outside function list)
  01798:  movs r1, #1                       
  0179a:  ldr r0, [pc, #0x54]               -> peripheral
  0179c:  bl #0x1814                        -> 0x01814 (outside function list)
  017a0:  b #0x17b4                         -> 0x017b4 (outside function list)
  017a2:  adds r0, r4, #1                   
  017a4:  uxth r4, r0                       
  017a6:  movw r0, #0x1388                  
  017aa:  cmp r4, r0                        
  017ac:  ble #0x17b4                       
  017ae:  movs r4, #0                       
  017b0:  movs r0, #0                       
  017b2:  pop {r4, pc}                      
  017b4:  movs r1, #0x20                    
  017b6:  ldr r0, [pc, #0x38]               -> peripheral
  017b8:  bl #0x189e                        -> 0x0189e (outside function list)
  017bc:  cmp r0, #0                        
  017be:  beq #0x17a2                       
  017c0:  ldr r0, [pc, #0x2c]               -> peripheral
  017c2:  bl #0x1974                        -> 0x01974 (outside function list)
  017c6:  b #0x17d8                         -> 0x017d8 (outside function list)
  017c8:  adds r0, r4, #1                   
  017ca:  uxth r4, r0                       
  017cc:  cmp.w r4, #0x3e8                  
  017d0:  ble #0x17d8                       
  017d2:  movs r4, #0                       
  017d4:  movs r0, #0                       
  017d6:  b #0x17b2                         -> 0x017b2 (outside function list)
  017d8:  ldr r0, [pc, #0x14]               -> peripheral
  017da:  bl #0x1884                        -> 0x01884 (outside function list)
  017de:  cmp r0, #0                        
  017e0:  bne #0x17c8                       
  017e2:  movs r1, #1                       
  017e4:  ldr r0, [pc, #8]                  -> peripheral
  017e6:  bl #0x1840                        -> 0x01840 (outside function list)
  017ea:  movs r0, #1                       
  017ec:  b #0x17b2                         -> 0x017b2 (outside function list)
  ; --- literal pool @0x017f0 (1 words) - OUTSIDE function bounds ---
  017f0:  .word 0x40020800  ; peripheral
```

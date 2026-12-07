use std::io::{self, Read};

const PATTERN: [char; 6] = ['r', 'o', 'y', 'g', 'b', 'v'];

fn position(instr: &char) -> u32 {
    PATTERN.iter().position(|c| c == instr).unwrap() as u32
}

fn distance(instructions: &str) -> u32 {
    let mut prev = 'r';
    let mut cost: u32 = 0;
    for curr in instructions.chars() {
        let prev_pos = position(&prev);
        let curr_pos = position(&curr);    
        cost += 
            if curr_pos > prev_pos { curr_pos - prev_pos } 
            else { 6 - (prev_pos - curr_pos) };
        prev = curr;
    }
    return cost;
}

fn rearrange(instructions: String) -> String {
    let mut chars: Vec<char> = instructions.chars().collect();
    chars.sort_by(|c1, c2| {
        let c1 = if position(c1) == 0 { 6 } else { position(c1) }; 
        let c2 = if position(c2) == 0 { 6 } else { position(c2) }; 
        c2.cmp(&c1)
    });
    chars.iter().collect::<String>()
}

fn main() -> io::Result<()> {
    let mut buffer = String::new();
    io::stdin().read_to_string(&mut buffer)?;

    // Trim the whitespaces if any
    buffer = buffer.trim().to_string();

    // Print the original cost
    println!("Current Program's distance: {}", distance(&buffer));

    // Solving for rearranging and max distance
    buffer = rearrange(buffer);
    println!("Optimized program's distance: {}", {distance(&buffer)});

    Ok(())
}

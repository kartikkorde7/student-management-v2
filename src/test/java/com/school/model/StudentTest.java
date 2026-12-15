package com.school.model;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;

class StudentTest {

    @Test
    void testStudentCreation() {
        Student student = new Student(1, "Mayur", "mayur@gmail.com", "Java", 85);

        assertEquals(1, student.getId());
        assertEquals("Mayur", student.getName());
        assertEquals("mayur@gmail.com", student.getEmail());
        assertEquals("Java", student.getCourse());
        assertEquals(85, student.getMarks());
    }

    @Test
    void testGradeAPlus() {
        Student student = new Student(1, "Mayur", "mayur@gmail.com", "Java", 95);
        assertEquals("A+", student.getGrade());
    }

    @Test
    void testGradeA() {
        Student student = new Student(1, "Mayur", "mayur@gmail.com", "Java", 85);
        assertEquals("A", student.getGrade());
    }

    @Test
    void testGradeB() {
        Student student = new Student(1, "Mayur", "mayur@gmail.com", "Java", 75);
        assertEquals("B", student.getGrade());
    }

    @Test
    void testGradeC() {
        Student student = new Student(1, "Mayur", "mayur@gmail.com", "Java", 65);
        assertEquals("C", student.getGrade());
    }

    @Test
    void testGradeD() {
        Student student = new Student(1, "Mayur", "mayur@gmail.com", "Java", 55);
        assertEquals("D", student.getGrade());
    }

    @Test
    void testGradeF() {
        Student student = new Student(1, "Mayur", "mayur@gmail.com", "Java", 35);
        assertEquals("F", student.getGrade());
    }

    @Test
    void testStudentPass() {
        Student student = new Student(1, "Mayur", "mayur@gmail.com", "Java", 75);
        assertEquals("Pass", student.getPerformance());
    }

    @Test
    void testStudentFail() {
        Student student = new Student(1, "Mayur", "mayur@gmail.com", "Java", 40);
        assertEquals("Needs Improvement", student.getPerformance());
    }
}
